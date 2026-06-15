import { NextRequest, NextResponse } from "next/server";
import { requireAuth, isAuthContext } from "@/middleware/auth";
import { isCompanyRole } from "@/middleware/rbac";
import { prisma } from "@/lib/prisma";
import { ListingStatus } from "@prisma/client";

interface UnitRow {
  projectName: string;
  unitName: string;
  bhk?: number;
  area: number;
  price: number;
  floor?: number;
}

// Parses a CSV string where the first row is a header.
// Expected columns (order flexible): projectName, unitName, bhk, area, price, floor
function parseCsv(text: string): UnitRow[] {
  const lines = text.split(/\r?\n/).filter((l) => l.trim().length > 0);
  if (lines.length < 2) return [];

  const headers = lines[0].split(",").map((h) => h.trim().toLowerCase());

  return lines.slice(1).map((line) => {
    const values = line.split(",").map((v) => v.trim());
    const row: Record<string, string> = {};
    headers.forEach((h, i) => { row[h] = values[i] ?? ""; });

    return {
      projectName: row["projectname"] ?? "",
      unitName:    row["unitname"]    ?? "",
      bhk:   row["bhk"]   ? Number(row["bhk"])   : undefined,
      area:  Number(row["area"]  ?? 0),
      price: Number(row["price"] ?? 0),
      floor: row["floor"] ? Number(row["floor"]) : undefined,
    };
  });
}

export async function POST(req: NextRequest) {
  try {
    const auth = await requireAuth(req);
    if (!isAuthContext(auth)) return auth;
    if (!isCompanyRole(auth)) {
      return NextResponse.json(
        { success: false, error: "Forbidden: only company accounts can access this resource" },
        { status: 403 }
      );
    }

    const company = await prisma.company.findUnique({ where: { userId: auth.userId }, select: { id: true } });
    if (!company) return NextResponse.json({ success: false, error: "Company profile not found" }, { status: 404 });

    const formData = await req.formData();
    const file = formData.get("file");

    if (!file || typeof file === "string") {
      return NextResponse.json({ success: false, error: "A CSV or JSON file is required" }, { status: 422 });
    }

    const uploadedFile = file as File;
    const text = await uploadedFile.text();
    const fileName = uploadedFile.name?.toLowerCase() ?? "";
    const isCsv = fileName.endsWith(".csv") || uploadedFile.type === "text/csv";

    let rows: UnitRow[];
    if (isCsv) {
      rows = parseCsv(text);
      if (rows.length === 0) {
        return NextResponse.json(
          { success: false, error: "CSV is empty or missing data rows. First row must be a header." },
          { status: 422 }
        );
      }
    } else {
      try {
        rows = JSON.parse(text);
        if (!Array.isArray(rows)) throw new Error("Expected a JSON array");
      } catch {
        return NextResponse.json(
          { success: false, error: "Invalid file format. Upload a CSV file or a JSON array of unit objects." },
          { status: 422 }
        );
      }
    }

    if (rows.length === 0) {
      return NextResponse.json({ success: false, error: "File is empty" }, { status: 422 });
    }

    const invalid = rows.filter((r) => !r.projectName || !r.unitName || !r.area || !r.price);
    if (invalid.length > 0) {
      return NextResponse.json(
        { success: false, error: `${invalid.length} row(s) missing required fields (projectName, unitName, area, price)` },
        { status: 422 }
      );
    }

    const projectMap = new Map<string, string>();
    let created = 0;

    for (const row of rows) {
      if (!projectMap.has(row.projectName)) {
        const project = await prisma.project.upsert({
          where: { id: `${company.id}-${row.projectName}` },
          create: { companyId: company.id, name: row.projectName },
          update: {},
          select: { id: true },
        }).catch(async () => {
          const existing = await prisma.project.findFirst({
            where: { companyId: company.id, name: row.projectName },
            select: { id: true },
          });
          if (existing) return existing;
          return prisma.project.create({
            data: { companyId: company.id, name: row.projectName },
            select: { id: true },
          });
        });
        projectMap.set(row.projectName, project.id);
      }

      await prisma.unit.create({
        data: {
          projectId: projectMap.get(row.projectName)!,
          name: row.unitName,
          bhk: row.bhk ?? null,
          area: row.area,
          price: row.price,
          floor: row.floor ?? null,
          status: ListingStatus.PENDING,
        },
      });
      created++;
    }

    return NextResponse.json(
      { success: true, message: `Bulk import complete: ${created} unit(s) imported across ${projectMap.size} project(s)` },
      { status: 201 }
    );
  } catch (err) {
    console.error("[company/bulk-import POST]", err);
    return NextResponse.json({ success: false, error: "Internal server error" }, { status: 500 });
  }
}
