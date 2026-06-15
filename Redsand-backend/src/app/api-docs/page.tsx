"use client";

import { useEffect, useRef, useState } from "react";
import SwaggerUI from "swagger-ui-react";
import "swagger-ui-react/swagger-ui.css";

export default function ApiDocsPage() {
  const [spec, setSpec] = useState<object | null>(null);
  const originalError = useRef<typeof console.error | null>(null);

  useEffect(() => {
    // swagger-ui-react uses legacy UNSAFE_componentWillReceiveProps internally;
    // suppress the React strict-mode warning since it's an upstream library issue.
    originalError.current = console.error;
    console.error = (...args: unknown[]) => {
      if (typeof args[0] === "string" && args[0].includes("UNSAFE_componentWillReceiveProps")) return;
      originalError.current?.(...args);
    };
    return () => {
      if (originalError.current) console.error = originalError.current;
    };
  }, []);

  useEffect(() => {
    fetch("/api/docs")
      .then((res) => res.json())
      .then((data) => {
        // Ensure swagger-client always gets an absolute http(s) URL,
        // otherwise it may inherit a chrome-extension:// base and fail CORS.
        data.servers = [{ url: window.location.origin, description: "Current server" }];
        setSpec(data);
      })
      .catch((err) => console.error("Failed to load API spec:", err));
  }, []);

  if (!spec) {
    return (
      <div style={{ padding: "2rem", fontFamily: "sans-serif" }}>
        Loading API docs...
      </div>
    );
  }

  return (
    <SwaggerUI
      spec={spec}
      defaultModelsExpandDepth={1}
      defaultModelExpandDepth={2}
      docExpansion="list"
    />
  );
}
