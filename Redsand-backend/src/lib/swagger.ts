const spec: Record<string, any> = {
  openapi: "3.0.0",
  info: {
    title: "Redsand API",
    version: "1.0.0",
    description: "REST API documentation for the Redsand real-estate platform",
  },
  servers: [
    {
      url: "/",
      description: "Local server",
    },
  ],
  components: {
    securitySchemes: {
      bearerAuth: {
        type: "http",
        scheme: "bearer",
        bearerFormat: "JWT",
      },
    },
    schemas: {
      // ── Enums ──────────────────────────────────────────────
      Role: {
        type: "string",
        enum: ["USER", "OWNER", "SELLER", "COMPANY", "ADMIN"],
      },
      ListingPurpose: { type: "string", enum: ["RENT", "SALE"] },
      ListingStatus: {
        type: "string",
        enum: ["PENDING", "ACTIVE", "RENTED", "SOLD", "REJECTED"],
      },
      PropertyType: {
        type: "string",
        enum: ["APARTMENT", "VILLA", "PLOT", "COMMERCIAL", "PG"],
      },
      ListingType: {
        type: "string",
        enum: ["DIRECT_RESALE", "UNDER_CONSTRUCTION", "AUCTION"],
      },
      FurnishingStatus: {
        type: "string",
        enum: ["UNFURNISHED", "SEMI_FURNISHED", "FULLY_FURNISHED"],
      },
      LeadStatus: {
        type: "string",
        enum: ["NEW", "CONTACTED", "SITE_VISIT", "NEGOTIATION", "CLOSED", "LOST"],
      },
      LeadScore: { type: "string", enum: ["HOT", "WARM", "COLD"] },

      SiteVisitStatus: {
        type: "string",
        enum: ["SCHEDULED", "COMPLETED", "CANCELLED"],
      },
      MediaType: { type: "string", enum: ["IMAGE", "VIDEO", "DOCUMENT"] },
      NotificationType: {
        type: "string",
        enum: [
          "NEW_INTEREST",
          "MESSAGE",
          "SITE_VISIT",
          "LISTING_APPROVED",
          "LISTING_REJECTED",
          "PLAN_EXPIRING",
          "PAYMENT_SUCCESS",
          "OTP",
          "PRICE_DROP",
        ],
      },
      NotificationChannel: {
        type: "string",
        enum: ["EMAIL", "SMS", "PUSH", "IN_APP", "WHATSAPP"],
      },
      ModerationStatus: {
        type: "string",
        enum: ["PENDING", "APPROVED", "REJECTED"],
      },
      ModerationEntityType: {
        type: "string",
        enum: ["LISTING", "USER", "REVIEW", "COMPANY"],
      },
      ProjectStatus: {
        type: "string",
        enum: ["UPCOMING", "ONGOING", "COMPLETED"],
      },
      TicketStatus: {
        type: "string",
        enum: ["OPEN", "IN_PROGRESS", "RESOLVED", "CLOSED"],
      },

      // ── Models ─────────────────────────────────────────────
      User: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          name: { type: "string" },
          email: { type: "string", format: "email" },
          phone: { type: "string" },
          role: { $ref: "#/components/schemas/Role" },
          isVerified: { type: "boolean" },
          isActive: { type: "boolean" },
          avatar: { type: "string", nullable: true },
          preferences: { type: "object", nullable: true },
          createdAt: { type: "string", format: "date-time" },
          updatedAt: { type: "string", format: "date-time" },
        },
        required: ["id", "name", "email", "phone", "role"],
      },

      Listing: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          ownerId: { type: "string", format: "uuid" },
          purpose: { $ref: "#/components/schemas/ListingPurpose" },
          type: { $ref: "#/components/schemas/PropertyType" },
          listingType: {
            $ref: "#/components/schemas/ListingType",
            nullable: true,
          },
          bhk: { type: "integer", nullable: true },
          area: { type: "number" },
          rent: { type: "number", nullable: true },
          price: { type: "number", nullable: true },
          furnishing: {
            $ref: "#/components/schemas/FurnishingStatus",
            nullable: true,
          },
          description: { type: "string" },
          amenities: { type: "array", items: { type: "string" } },
          address: { type: "string" },
          city: { type: "string" },
          locality: { type: "string" },
          lat: { type: "number" },
          lng: { type: "number" },
          status: { $ref: "#/components/schemas/ListingStatus" },
          viewCount: { type: "integer" },
          reraId: { type: "string", nullable: true },
          createdAt: { type: "string", format: "date-time" },
          updatedAt: { type: "string", format: "date-time" },
        },
        required: [
          "id",
          "ownerId",
          "purpose",
          "type",
          "area",
          "description",
          "amenities",
          "address",
          "city",
          "locality",
          "lat",
          "lng",
          "status",
        ],
      },

      ListingMedia: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          listingId: { type: "string", format: "uuid" },
          filePath: { type: "string" },
          type: { $ref: "#/components/schemas/MediaType" },
          order: { type: "integer" },
          createdAt: { type: "string", format: "date-time" },
        },
        required: ["id", "listingId", "filePath", "type"],
      },


      Company: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          userId: { type: "string", format: "uuid" },
          name: { type: "string" },
          reraId: { type: "string", nullable: true },
          isVerified: { type: "boolean" },
          logo: { type: "string", nullable: true },
          createdAt: { type: "string", format: "date-time" },
          updatedAt: { type: "string", format: "date-time" },
        },
        required: ["id", "userId", "name"],
      },

      Project: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          companyId: { type: "string", format: "uuid" },
          name: { type: "string" },
          description: { type: "string", nullable: true },
          launchDate: {
            type: "string",
            format: "date-time",
            nullable: true,
          },
          phase: { type: "string", nullable: true },
          status: { $ref: "#/components/schemas/ProjectStatus" },
          createdAt: { type: "string", format: "date-time" },
          updatedAt: { type: "string", format: "date-time" },
        },
        required: ["id", "companyId", "name", "status"],
      },

      Unit: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          projectId: { type: "string", format: "uuid" },
          name: { type: "string" },
          bhk: { type: "integer", nullable: true },
          area: { type: "number" },
          price: { type: "number" },
          floor: { type: "integer", nullable: true },
          status: { $ref: "#/components/schemas/ListingStatus" },
          createdAt: { type: "string", format: "date-time" },
        },
        required: ["id", "projectId", "name", "area", "price"],
      },

      Agent: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          companyId: { type: "string", format: "uuid" },
          name: { type: "string" },
          email: { type: "string", format: "email" },
          phone: { type: "string" },
          isActive: { type: "boolean" },
          createdAt: { type: "string", format: "date-time" },
        },
        required: ["id", "companyId", "name", "email", "phone"],
      },


      Lead: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          listingId: { type: "string", format: "uuid" },
          buyerId: { type: "string", format: "uuid" },
          status: { $ref: "#/components/schemas/LeadStatus" },
          score: { $ref: "#/components/schemas/LeadScore" },
          assignedTo: { type: "string", format: "uuid", nullable: true },
          createdAt: { type: "string", format: "date-time" },
          updatedAt: { type: "string", format: "date-time" },
        },
        required: ["id", "listingId", "buyerId", "status", "score"],
      },

      SiteVisit: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          listingId: { type: "string", format: "uuid" },
          seekerId: { type: "string", format: "uuid" },
          scheduledAt: { type: "string", format: "date-time" },
          status: { $ref: "#/components/schemas/SiteVisitStatus" },
          createdAt: { type: "string", format: "date-time" },
        },
        required: ["id", "listingId", "seekerId", "scheduledAt", "status"],
      },

      Review: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          reviewerId: { type: "string", format: "uuid" },
          revieweeId: { type: "string", format: "uuid" },
          listingId: { type: "string", format: "uuid" },
          rating: { type: "integer", minimum: 1, maximum: 5 },
          body: { type: "string" },
          createdAt: { type: "string", format: "date-time" },
        },
        required: [
          "id",
          "reviewerId",
          "revieweeId",
          "listingId",
          "rating",
          "body",
        ],
      },

      Notification: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          userId: { type: "string", format: "uuid" },
          type: { $ref: "#/components/schemas/NotificationType" },
          channel: { $ref: "#/components/schemas/NotificationChannel" },
          title: { type: "string" },
          body: { type: "string" },
          payload: { type: "object", nullable: true },
          readAt: { type: "string", format: "date-time", nullable: true },
          createdAt: { type: "string", format: "date-time" },
        },
        required: ["id", "userId", "type", "channel", "title", "body"],
      },

      ModerationQueue: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          entityType: { $ref: "#/components/schemas/ModerationEntityType" },
          entityId: { type: "string", format: "uuid" },
          status: { $ref: "#/components/schemas/ModerationStatus" },
          reviewerId: { type: "string", format: "uuid", nullable: true },
          note: { type: "string", nullable: true },
          createdAt: { type: "string", format: "date-time" },
        },
        required: ["id", "entityType", "entityId", "status"],
      },

      AuditLog: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          userId: { type: "string", format: "uuid" },
          action: { type: "string" },
          entityType: { type: "string" },
          entityId: { type: "string", format: "uuid" },
          oldVal: { type: "object", nullable: true },
          newVal: { type: "object", nullable: true },
          ts: { type: "string", format: "date-time" },
        },
        required: ["id", "userId", "action", "entityType", "entityId", "ts"],
      },

      MaintenanceTicket: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          listingId: { type: "string", format: "uuid" },
          raisedBy: { type: "string", format: "uuid" },
          status: { $ref: "#/components/schemas/TicketStatus" },
          resolvedAt: { type: "string", format: "date-time", nullable: true },
          createdAt: { type: "string", format: "date-time" },
        },
        required: ["id", "listingId", "raisedBy", "status"],
      },

      FeatureFlag: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          key: { type: "string" },
          value: { type: "object" },
          enabled: { type: "boolean" },
          updatedBy: { type: "string", format: "uuid" },
          updatedAt: { type: "string", format: "date-time" },
        },
        required: ["id", "key", "value", "enabled", "updatedBy"],
      },

      UserBlock: {
        type: "object",
        properties: {
          blockerId: { type: "string", format: "uuid" },
          blockedId: { type: "string", format: "uuid" },
          createdAt: { type: "string", format: "date-time" },
        },
        required: ["blockerId", "blockedId"],
      },

      ContactEvent: {
        type: "object",
        properties: {
          id: { type: "string", format: "uuid" },
          seekerId: { type: "string", format: "uuid" },
          listingId: { type: "string", format: "uuid" },
          revealedAt: { type: "string", format: "date-time" },
          type: { type: "string" },
        },
        required: ["id", "seekerId", "listingId", "type"],
      },

      // ── Common response wrappers ───────────────────────────
      ApiSuccess: {
        type: "object",
        properties: {
          success: { type: "boolean", example: true },
          data: { type: "object" },
          message: { type: "string" },
        },
        required: ["success"],
      },
      ApiError: {
        type: "object",
        properties: {
          success: { type: "boolean", example: false },
          error: { type: "string" },
          message: { type: "string" },
        },
        required: ["success", "error"],
      },
      PaginatedResponse: {
        type: "object",
        properties: {
          success: { type: "boolean" },
          data: { type: "array", items: {} },
          total: { type: "integer" },
          page: { type: "integer" },
          limit: { type: "integer" },
        },
      },
    },
  },
  security: [{ bearerAuth: [] }],
  paths: {
    // ── Health ────────────────────────────────────────────
    "/api/health": {
      get: {
        tags: ["Health"],
        summary: "Health check",
        security: [],
        responses: {
          "200": {
            description: "Service is healthy",
            content: {
              "application/json": {
                schema: {
                  type: "object",
                  properties: { status: { type: "string", example: "ok" } },
                },
              },
            },
          },
        },
      },
    },

    // ── Auth ──────────────────────────────────────────────
    "/api/auth/register": {
      post: {
        tags: ["Auth"],
        summary: "Register a new user",
        security: [],
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["name", "email", "phone", "password", "role"],
                properties: {
                  name: { type: "string" },
                  email: { type: "string", format: "email" },
                  phone: { type: "string" },
                  password: { type: "string", format: "password" },
                  role: { $ref: "#/components/schemas/Role" },
                },
              },
            },
          },
        },
        responses: {
          "201": {
            description: "User registered",
            content: {
              "application/json": {
                schema: {
                  allOf: [
                    { $ref: "#/components/schemas/ApiSuccess" },
                    {
                      properties: {
                        data: { $ref: "#/components/schemas/User" },
                      },
                    },
                  ],
                },
              },
            },
          },
          "409": { description: "Email or phone already exists" },
        },
      },
    },
    "/api/auth/login": {
      post: {
        tags: ["Auth"],
        summary: "Login with email & password",
        security: [],
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["email", "password"],
                properties: {
                  email: { type: "string", format: "email" },
                  password: { type: "string" },
                },
              },
            },
          },
        },
        responses: {
          "200": {
            description: "Tokens returned",
            content: {
              "application/json": {
                schema: {
                  type: "object",
                  properties: {
                    accessToken: { type: "string" },
                    refreshToken: { type: "string" },
                    user: { $ref: "#/components/schemas/User" },
                  },
                },
              },
            },
          },
          "401": { description: "Invalid credentials" },
        },
      },
    },
    "/api/auth/refresh": {
      post: {
        tags: ["Auth"],
        summary: "Refresh access token",
        security: [],
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["refreshToken"],
                properties: { refreshToken: { type: "string" } },
              },
            },
          },
        },
        responses: {
          "200": { description: "New access token" },
          "401": { description: "Invalid refresh token" },
        },
      },
    },
    "/api/auth/logout": {
      post: {
        tags: ["Auth"],
        summary: "Logout current session",
        security: [{ bearerAuth: [] }],
        responses: {
          "200": {
            description: "Logged out",
            content: {
              "application/json": {
                schema: {
                  allOf: [
                    { $ref: "#/components/schemas/ApiSuccess" },
                    {
                      properties: {
                        message: { type: "string", example: "Logged out successfully" },
                      },
                    },
                  ],
                },
              },
            },
          },
          "401": { $ref: "#/components/responses/Unauthorized" },
          "500": { $ref: "#/components/responses/InternalError" },
        },
      },
    },

    // ── User ──────────────────────────────────────────────
    "/api/user": {
      get: {
        tags: ["User"],
        summary: "Get own profile",
        responses: {
          "200": {
            description: "User profile",
            content: {
              "application/json": {
                schema: {
                  allOf: [
                    { $ref: "#/components/schemas/ApiSuccess" },
                    {
                      properties: {
                        data: { $ref: "#/components/schemas/User" },
                      },
                    },
                  ],
                },
              },
            },
          },
        },
      },
    },
    "/api/user/profile": {
      patch: {
        tags: ["User"],
        summary: "Update own profile",
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: {
                  name: { type: "string" },
                  avatar: { type: "string" },
                  preferences: { type: "object" },
                },
              },
            },
          },
        },
        responses: {
          "200": {
            description: "Updated user",
            content: {
              "application/json": {
                schema: {
                  allOf: [
                    { $ref: "#/components/schemas/ApiSuccess" },
                    {
                      properties: {
                        data: { $ref: "#/components/schemas/User" },
                      },
                    },
                  ],
                },
              },
            },
          },
        },
      },
    },
    "/api/user/saved-listings": {
      get: {
        tags: ["User"],
        summary: "Get saved listings",
        responses: {
          "200": {
            description: "List of saved listings",
            content: {
              "application/json": {
                schema: {
                  allOf: [
                    { $ref: "#/components/schemas/PaginatedResponse" },
                    {
                      properties: {
                        data: {
                          type: "array",
                          items: { $ref: "#/components/schemas/Listing" },
                        },
                      },
                    },
                  ],
                },
              },
            },
          },
        },
      },
      post: {
        tags: ["User"],
        summary: "Save a listing",
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["listingId"],
                properties: {
                  listingId: { type: "string", format: "uuid" },
                },
              },
            },
          },
        },
        responses: { "201": { description: "Listing saved" } },
      },
    },
    "/api/user/site-visits": {
      get: {
        tags: ["User"],
        summary: "Get scheduled site visits",
        responses: {
          "200": {
            description: "List of site visits",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: { $ref: "#/components/schemas/SiteVisit" },
                },
              },
            },
          },
        },
      },
      post: {
        tags: ["User"],
        summary: "Schedule a site visit",
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["listingId", "scheduledAt"],
                properties: {
                  listingId: { type: "string", format: "uuid" },
                  scheduledAt: { type: "string", format: "date-time" },
                },
              },
            },
          },
        },
        responses: {
          "201": {
            description: "Site visit created",
            content: {
              "application/json": {
                schema: {
                  allOf: [
                    { $ref: "#/components/schemas/ApiSuccess" },
                    {
                      properties: {
                        data: { $ref: "#/components/schemas/SiteVisit" },
                      },
                    },
                  ],
                },
              },
            },
          },
        },
      },
    },

    // ── Owner ─────────────────────────────────────────────
    "/api/owner": {
      get: {
        tags: ["Owner"],
        summary: "Get owner profile",
        responses: {
          "200": {
            description: "Owner/user object",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/User" },
              },
            },
          },
        },
      },
    },
    "/api/owner/listings": {
      get: {
        tags: ["Owner"],
        summary: "Get owner listings",
        parameters: [
          { name: "page", in: "query", schema: { type: "integer" } },
          { name: "limit", in: "query", schema: { type: "integer" } },
          {
            name: "status",
            in: "query",
            schema: { $ref: "#/components/schemas/ListingStatus" },
          },
        ],
        responses: {
          "200": {
            description: "Paginated listings",
            content: {
              "application/json": {
                schema: {
                  allOf: [
                    { $ref: "#/components/schemas/PaginatedResponse" },
                    {
                      properties: {
                        data: {
                          type: "array",
                          items: { $ref: "#/components/schemas/Listing" },
                        },
                      },
                    },
                  ],
                },
              },
            },
          },
        },
      },
      post: {
        tags: ["Owner"],
        summary: "Create a new listing",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: [
                  "purpose",
                  "type",
                  "area",
                  "description",
                  "address",
                  "city",
                  "locality",
                  "lat",
                  "lng",
                ],
                properties: {
                  purpose: { $ref: "#/components/schemas/ListingPurpose" },
                  type: { $ref: "#/components/schemas/PropertyType" },
                  listingType: { $ref: "#/components/schemas/ListingType" },
                  bhk: { type: "integer" },
                  area: { type: "number" },
                  rent: { type: "number" },
                  price: { type: "number" },
                  furnishing: { $ref: "#/components/schemas/FurnishingStatus" },
                  description: { type: "string" },
                  amenities: { type: "array", items: { type: "string" } },
                  address: { type: "string" },
                  city: { type: "string" },
                  locality: { type: "string" },
                  lat: { type: "number" },
                  lng: { type: "number" },
                  reraId: { type: "string" },
                },
              },
            },
          },
        },
        responses: {
          "201": {
            description: "Listing created",
            content: {
              "application/json": {
                schema: {
                  allOf: [
                    { $ref: "#/components/schemas/ApiSuccess" },
                    {
                      properties: {
                        data: { $ref: "#/components/schemas/Listing" },
                      },
                    },
                  ],
                },
              },
            },
          },
        },
      },
    },
    "/api/owner/listings/{id}": {
      get: {
        tags: ["Owner"],
        summary: "Get a single listing",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "200": {
            description: "Listing detail",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/Listing" },
              },
            },
          },
          "404": { description: "Not found" },
        },
      },
      patch: {
        tags: ["Owner"],
        summary: "Update a listing",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          content: {
            "application/json": {
              schema: { $ref: "#/components/schemas/Listing" },
            },
          },
        },
        responses: { "200": { description: "Updated listing" } },
      },
      delete: {
        tags: ["Owner"],
        summary: "Delete a listing",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: { "204": { description: "Deleted" } },
      },
    },
    "/api/owner/listings/{id}/media": {
      post: {
        tags: ["Owner"],
        summary: "Upload media for a listing",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          content: {
            "multipart/form-data": {
              schema: {
                type: "object",
                properties: {
                  file: { type: "string", format: "binary" },
                  type: { $ref: "#/components/schemas/MediaType" },
                  order: { type: "integer" },
                },
              },
            },
          },
        },
        responses: {
          "201": {
            description: "Media uploaded",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/ListingMedia" },
              },
            },
          },
        },
      },
    },
    "/api/owner/listings/{id}/media/{mediaId}": {
      delete: {
        tags: ["Owner"],
        summary: "Delete a media item",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
          {
            name: "mediaId",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: { "204": { description: "Deleted" } },
      },
    },
    "/api/owner/interests": {
      get: {
        tags: ["Owner"],
        summary: "View buyer interests / leads for owner's listings",
        responses: {
          "200": {
            description: "Leads",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: { $ref: "#/components/schemas/Lead" },
                },
              },
            },
          },
        },
      },
    },
    "/api/owner/analytics": {
      get: {
        tags: ["Owner"],
        summary: "Owner analytics dashboard",
        responses: {
          "200": {
            description: "Analytics data",
            content: {
              "application/json": { schema: { type: "object" } },
            },
          },
        },
      },
    },

    // ── Seller ────────────────────────────────────────────
    "/api/seller": {
      get: {
        tags: ["Seller"],
        summary: "Get seller profile",
        security: [{ bearerAuth: [] }],
        responses: {
          "200": {
            description: "Seller/user object",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/User" },
              },
            },
          },
          "401": { description: "Unauthorized" },
        },
      },
    },
    "/api/seller/listings": {
      get: {
        tags: ["Seller"],
        summary: "List seller properties",
        security: [{ bearerAuth: [] }],
        responses: {
          "200": {
            description: "Listings",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: { $ref: "#/components/schemas/Listing" },
                },
              },
            },
          },
          "401": { description: "Unauthorized" },
        },
      },
      post: {
        tags: ["Seller"],
        summary: "Create a listing",
        security: [{ bearerAuth: [] }],
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: { $ref: "#/components/schemas/Listing" },
            },
          },
        },
        responses: {
          "201": { description: "Created" },
          "401": { description: "Unauthorized" },
        },
      },
    },
    "/api/seller/listings/{id}": {
      get: {
        tags: ["Seller"],
        summary: "Get listing details",
        security: [{ bearerAuth: [] }],
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "200": {
            description: "Listing",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/Listing" },
              },
            },
          },
          "401": { description: "Unauthorized" },
          "404": { description: "Not found" },
        },
      },
      patch: {
        tags: ["Seller"],
        summary: "Update a listing",
        security: [{ bearerAuth: [] }],
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: { $ref: "#/components/schemas/Listing" },
            },
          },
        },
        responses: {
          "200": { description: "Updated" },
          "401": { description: "Unauthorized" },
          "404": { description: "Not found" },
        },
      },
      delete: {
        tags: ["Seller"],
        summary: "Delete a listing",
        security: [{ bearerAuth: [] }],
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "204": { description: "Deleted" },
          "401": { description: "Unauthorized" },
          "404": { description: "Not found" },
        },
      },
    },
    "/api/seller/listings/{id}/media": {
      post: {
        tags: ["Seller"],
        summary: "Upload listing media",
        security: [{ bearerAuth: [] }],
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          required: true,
          content: {
            "multipart/form-data": {
              schema: {
                type: "object",
                properties: {
                  file: { type: "string", format: "binary" },
                },
              },
            },
          },
        },
        responses: {
          "201": { description: "Media uploaded" },
          "401": { description: "Unauthorized" },
          "404": { description: "Listing not found" },
        },
      },
    },
    "/api/seller/listings/{id}/media/{mediaId}": {
      delete: {
        tags: ["Seller"],
        summary: "Delete listing media",
        security: [{ bearerAuth: [] }],
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
          {
            name: "mediaId",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "204": { description: "Media deleted" },
          "401": { description: "Unauthorized" },
          "404": { description: "Not found" },
        },
      },
    },
    "/api/seller/leads": {
      get: {
        tags: ["Seller"],
        summary: "Get sales leads",
        security: [{ bearerAuth: [] }],
        responses: {
          "200": {
            description: "Leads",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: { $ref: "#/components/schemas/Lead" },
                },
              },
            },
          },
          "401": { description: "Unauthorized" },
        },
      },
    },
    "/api/seller/leads/{id}/counter-offer": {
      post: {
        tags: ["Seller"],
        summary: "Send a counter offer",
        security: [{ bearerAuth: [] }],
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["price"],
                properties: { price: { type: "number" } },
              },
            },
          },
        },
        responses: {
          "200": { description: "Counter offer sent" },
          "401": { description: "Unauthorized" },
          "404": { description: "Lead not found" },
        },
      },
    },
    "/api/seller/analytics": {
      get: {
        tags: ["Seller"],
        summary: "Get sales analytics",
        security: [{ bearerAuth: [] }],
        responses: {
          "200": { description: "Analytics" },
          "401": { description: "Unauthorized" },
        },
      },
    },

    // ── Company ───────────────────────────────────────────
    "/api/company": {
      get: {
        tags: ["Company"],
        summary: "Get company profile",
        responses: {
          "200": {
            description: "Company profile",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/Company" },
              },
            },
          },
        },
      },
      post: {
        tags: ["Company"],
        summary: "Create company profile",
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["name"],
                properties: {
                  name: { type: "string" },
                  reraId: { type: "string" },
                  logo: { type: "string" },
                },
              },
            },
          },
        },
        responses: {
          "201": {
            description: "Company created",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/Company" },
              },
            },
          },
        },
      },
      put: {
        tags: ["Company"],
        summary: "Update company profile",
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: {
                  name: { type: "string" },
                  reraId: { type: "string" },
                  logo: { type: "string" },
                },
              },
            },
          },
        },
        responses: {
          "200": {
            description: "Company updated",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/Company" },
              },
            },
          },
        },
      },
    },
    "/api/company/projects": {
      get: {
        tags: ["Company"],
        summary: "List company projects",
        responses: {
          "200": {
            description: "Projects",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: { $ref: "#/components/schemas/Project" },
                },
              },
            },
          },
        },
      },
      post: {
        tags: ["Company"],
        summary: "Create a project",
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["name"],
                properties: {
                  name: { type: "string" },
                  description: { type: "string" },
                  launchDate: { type: "string", format: "date-time" },
                  phase: { type: "string" },
                  status: { $ref: "#/components/schemas/ProjectStatus" },
                },
              },
            },
          },
        },
        responses: {
          "201": {
            description: "Project created",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/Project" },
              },
            },
          },
        },
      },
    },
    "/api/company/projects/{id}/units": {
      get: {
        tags: ["Company"],
        summary: "List units in a project",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "200": {
            description: "Units",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: { $ref: "#/components/schemas/Unit" },
                },
              },
            },
          },
        },
      },
      post: {
        tags: ["Company"],
        summary: "Add a unit to a project",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["name", "area", "price"],
                properties: {
                  name: { type: "string" },
                  bhk: { type: "integer" },
                  area: { type: "number" },
                  price: { type: "number" },
                  floor: { type: "integer" },
                },
              },
            },
          },
        },
        responses: {
          "201": {
            description: "Unit added",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/Unit" },
              },
            },
          },
        },
      },
    },
    "/api/company/agents": {
      get: {
        tags: ["Company"],
        summary: "List company agents",
        responses: {
          "200": {
            description: "Agents",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: { $ref: "#/components/schemas/Agent" },
                },
              },
            },
          },
        },
      },
      post: {
        tags: ["Company"],
        summary: "Add an agent",
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["name", "email", "phone"],
                properties: {
                  name: { type: "string" },
                  email: { type: "string", format: "email" },
                  phone: { type: "string" },
                },
              },
            },
          },
        },
        responses: {
          "201": {
            description: "Agent created",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/Agent" },
              },
            },
          },
        },
      },
    },
    "/api/company/leads": {
      get: {
        tags: ["Company"],
        summary: "Company leads",
        responses: {
          "200": {
            description: "Leads",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: { $ref: "#/components/schemas/Lead" },
                },
              },
            },
          },
        },
      },
    },
    "/api/company/bulk-import": {
      post: {
        tags: ["Company"],
        summary: "Bulk import listings/units",
        requestBody: {
          content: {
            "multipart/form-data": {
              schema: {
                type: "object",
                properties: { file: { type: "string", format: "binary" } },
              },
            },
          },
        },
        responses: { "202": { description: "Import queued" } },
      },
    },
    "/api/company/analytics": {
      get: {
        tags: ["Company"],
        summary: "Company analytics",
        responses: { "200": { description: "Analytics" } },
      },
    },

    // ── Chat ──────────────────────────────────────────────
    "/api/chat/rooms": {
      get: {
        tags: ["Chat"],
        summary: "List chat rooms",
        responses: { "200": { description: "Rooms" } },
      },
      post: {
        tags: ["Chat"],
        summary: "Create or open a chat room",
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["participantId"],
                properties: {
                  participantId: { type: "string", format: "uuid" },
                },
              },
            },
          },
        },
        responses: { "201": { description: "Room created/found" } },
      },
    },
    "/api/chat/rooms/{roomId}": {
      get: {
        tags: ["Chat"],
        summary: "Get room details",
        parameters: [
          {
            name: "roomId",
            in: "path",
            required: true,
            schema: { type: "string" },
          },
        ],
        responses: { "200": { description: "Room" } },
      },
    },
    "/api/chat/rooms/{roomId}/messages": {
      get: {
        tags: ["Chat"],
        summary: "Get messages in a room",
        parameters: [
          {
            name: "roomId",
            in: "path",
            required: true,
            schema: { type: "string" },
          },
          { name: "page", in: "query", schema: { type: "integer" } },
          { name: "limit", in: "query", schema: { type: "integer" } },
        ],
        responses: { "200": { description: "Messages" } },
      },
      post: {
        tags: ["Chat"],
        summary: "Send a message",
        parameters: [
          {
            name: "roomId",
            in: "path",
            required: true,
            schema: { type: "string" },
          },
        ],
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["content"],
                properties: { content: { type: "string" } },
              },
            },
          },
        },
        responses: { "201": { description: "Message sent" } },
      },
    },
    "/api/chat/rooms/{roomId}/read": {
      post: {
        tags: ["Chat"],
        summary: "Mark messages as read",
        parameters: [
          {
            name: "roomId",
            in: "path",
            required: true,
            schema: { type: "string" },
          },
        ],
        responses: { "200": { description: "Marked" } },
      },
    },
    "/api/chat/block": {
      post: {
        tags: ["Chat"],
        summary: "Block a user",
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["userId"],
                properties: {
                  userId: { type: "string", format: "uuid" },
                },
              },
            },
          },
        },
        responses: {
          "201": {
            description: "User blocked",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/UserBlock" },
              },
            },
          },
        },
      },
    },
    "/api/chat/block/{userId}": {
      delete: {
        tags: ["Chat"],
        summary: "Unblock a user",
        parameters: [
          {
            name: "userId",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: { "204": { description: "Unblocked" } },
      },
    },

    // ── Notifications ─────────────────────────────────────
    "/api/notifications": {
      get: {
        tags: ["Notifications"],
        summary: "Get all notifications",
        security: [{ bearerAuth: [] }],
        responses: {
          "200": {
            description: "List of notifications with unread count",
            content: {
              "application/json": {
                schema: {
                  type: "object",
                  properties: {
                    success: { type: "boolean" },
                    data: {
                      type: "object",
                      properties: {
                        notifications: {
                          type: "array",
                          items: { $ref: "#/components/schemas/Notification" },
                        },
                        unreadCount: { type: "integer" },
                      },
                    },
                  },
                },
              },
            },
          },
          "401": { description: "Unauthorized" },
        },
      },
    },
    "/api/notifications/history": {
      get: {
        tags: ["Notifications"],
        summary: "Notification history (paginated)",
        security: [{ bearerAuth: [] }],
        parameters: [
          {
            name: "page",
            in: "query",
            schema: { type: "integer", default: 1 },
            description: "Page number",
          },
          {
            name: "limit",
            in: "query",
            schema: { type: "integer", default: 20 },
            description: "Items per page (max 100)",
          },
        ],
        responses: {
          "200": {
            description: "Paginated notification history",
            content: {
              "application/json": {
                schema: {
                  type: "object",
                  properties: {
                    success: { type: "boolean" },
                    data: {
                      type: "object",
                      properties: {
                        notifications: {
                          type: "array",
                          items: { $ref: "#/components/schemas/Notification" },
                        },
                        pagination: {
                          type: "object",
                          properties: {
                            page: { type: "integer" },
                            limit: { type: "integer" },
                            total: { type: "integer" },
                            totalPages: { type: "integer" },
                            hasNext: { type: "boolean" },
                            hasPrev: { type: "boolean" },
                          },
                        },
                      },
                    },
                  },
                },
              },
            },
          },
          "401": { description: "Unauthorized" },
        },
      },
    },
    "/api/notifications/{id}/read": {
      post: {
        tags: ["Notifications"],
        summary: "Mark a notification as read",
        security: [{ bearerAuth: [] }],
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "200": {
            description: "Notification marked as read",
            content: {
              "application/json": {
                schema: {
                  type: "object",
                  properties: {
                    success: { type: "boolean" },
                    data: { $ref: "#/components/schemas/Notification" },
                  },
                },
              },
            },
          },
          "401": { description: "Unauthorized" },
          "404": { description: "Notification not found" },
        },
      },
    },
    "/api/notifications/read-all": {
      post: {
        tags: ["Notifications"],
        summary: "Mark all notifications as read",
        security: [{ bearerAuth: [] }],
        responses: {
          "200": {
            description: "All notifications marked as read",
            content: {
              "application/json": {
                schema: {
                  type: "object",
                  properties: {
                    success: { type: "boolean" },
                    message: { type: "string" },
                    updatedCount: { type: "integer" },
                  },
                },
              },
            },
          },
          "401": { description: "Unauthorized" },
        },
      },
    },

    // ── Search ────────────────────────────────────────────
    "/api/search": {
      get: {
        tags: ["Search"],
        summary: "Full-text property search",
        security: [],
        parameters: [
          {
            name: "q",
            in: "query",
            required: true,
            schema: { type: "string" },
          },
          {
            name: "city",
            in: "query",
            schema: { type: "string" },
          },
          {
            name: "purpose",
            in: "query",
            schema: { $ref: "#/components/schemas/ListingPurpose" },
          },
          {
            name: "type",
            in: "query",
            schema: { $ref: "#/components/schemas/PropertyType" },
          },
          { name: "minPrice", in: "query", schema: { type: "number" } },
          { name: "maxPrice", in: "query", schema: { type: "number" } },
          { name: "page", in: "query", schema: { type: "integer" } },
          { name: "limit", in: "query", schema: { type: "integer" } },
        ],
        responses: {
          "200": {
            description: "Search results",
            content: {
              "application/json": {
                schema: {
                  allOf: [
                    { $ref: "#/components/schemas/PaginatedResponse" },
                    {
                      properties: {
                        data: {
                          type: "array",
                          items: { $ref: "#/components/schemas/Listing" },
                        },
                      },
                    },
                  ],
                },
              },
            },
          },
        },
      },
    },
    "/api/search/suggestions": {
      get: {
        tags: ["Search"],
        summary: "Autocomplete search suggestions",
        security: [],
        parameters: [
          {
            name: "q",
            in: "query",
            required: true,
            schema: { type: "string" },
          },
        ],
        responses: {
          "200": {
            description: "Suggestions",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: { type: "string" },
                },
              },
            },
          },
        },
      },
    },

    // ── Admin ─────────────────────────────────────────────
    "/api/admin/users": {
      get: {
        tags: ["Admin"],
        summary: "List all users",
        parameters: [
          { name: "page", in: "query", schema: { type: "integer" } },
          { name: "limit", in: "query", schema: { type: "integer" } },
          {
            name: "role",
            in: "query",
            schema: { $ref: "#/components/schemas/Role" },
          },
        ],
        responses: {
          "200": {
            description: "Users",
            content: {
              "application/json": {
                schema: {
                  allOf: [
                    { $ref: "#/components/schemas/PaginatedResponse" },
                    {
                      properties: {
                        data: {
                          type: "array",
                          items: { $ref: "#/components/schemas/User" },
                        },
                      },
                    },
                  ],
                },
              },
            },
          },
        },
      },
    },
    "/api/admin/users/{id}": {
      get: {
        tags: ["Admin"],
        summary: "Get user by ID",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "200": {
            description: "User",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/User" },
              },
            },
          },
        },
      },
      patch: {
        tags: ["Admin"],
        summary: "Update user",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: {
                  role: { $ref: "#/components/schemas/Role" },
                  isActive: { type: "boolean" },
                },
              },
            },
          },
        },
        responses: { "200": { description: "Updated" } },
      },
    },
    "/api/admin/users/{id}/status": {
      post: {
        tags: ["Admin"],
        summary: "Activate / deactivate a user",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["isActive"],
                properties: { isActive: { type: "boolean" } },
              },
            },
          },
        },
        responses: { "200": { description: "Status changed" } },
      },
    },
    "/api/admin/feature-flags": {
      get: {
        tags: ["Admin"],
        summary: "List feature flags",
        responses: {
          "200": {
            description: "Flags",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: { $ref: "#/components/schemas/FeatureFlag" },
                },
              },
            },
          },
        },
      },
    },
    "/api/admin/feature-flags/{key}": {
      get: {
        tags: ["Admin"],
        summary: "Get a feature flag",
        parameters: [
          { name: "key", in: "path", required: true, schema: { type: "string" } },
        ],
        responses: {
          "200": {
            description: "Feature flag",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/FeatureFlag" },
              },
            },
          },
        },
      },
      patch: {
        tags: ["Admin"],
        summary: "Update a feature flag",
        parameters: [
          { name: "key", in: "path", required: true, schema: { type: "string" } },
        ],
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: {
                  enabled: { type: "boolean" },
                  value: { type: "object" },
                },
              },
            },
          },
        },
        responses: { "200": { description: "Updated" } },
      },
    },
    "/api/admin/moderation": {
      get: {
        tags: ["Admin"],
        summary: "Moderation queue",
        responses: {
          "200": {
            description: "Moderation items",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: { $ref: "#/components/schemas/ModerationQueue" },
                },
              },
            },
          },
        },
      },
    },
    "/api/admin/reports": {
      get: {
        tags: ["Admin"],
        summary: "Platform reports",
        responses: { "200": { description: "Reports" } },
      },
    },
    "/api/admin/stats": {
      get: {
        tags: ["Admin"],
        summary: "Platform statistics",
        responses: { "200": { description: "Stats" } },
      },
    },
    "/api/admin/audit-logs": {
      get: {
        tags: ["Admin"],
        summary: "Audit logs",
        parameters: [
          { name: "page", in: "query", schema: { type: "integer" } },
          { name: "limit", in: "query", schema: { type: "integer" } },
        ],
        responses: {
          "200": {
            description: "Audit logs",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: { $ref: "#/components/schemas/AuditLog" },
                },
              },
            },
          },
        },
      },
    },

    "/api/auth/google": {
      post: {
        tags: ["Auth"],
        summary: "Google OAuth login / register",
        security: [],
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["idToken"],
                properties: {
                  idToken: {
                    type: "string",
                    description: "Firebase/Google ID token obtained from the client-side Google Sign-In SDK",
                  },
                },
              },
            },
          },
        },
        responses: {
          "200": {
            description: "Authenticated — existing user logged in or new user auto-registered",
            content: {
              "application/json": {
                schema: {
                  allOf: [
                    { $ref: "#/components/schemas/ApiSuccess" },
                    {
                      properties: {
                        accessToken: { type: "string" },
                        refreshToken: { type: "string" },
                        message: { type: "string", example: "Authenticated successfully" },
                        user: { $ref: "#/components/schemas/User" },
                      },
                    },
                  ],
                },
              },
            },
          },
          "400": { description: "Google account has no email address" },
          "401": { description: "Invalid or expired Google ID token" },
          "403": { description: "Account is disabled" },
          "422": { $ref: "#/components/responses/ValidationError" },
          "500": { $ref: "#/components/responses/InternalError" },
        },
      },
    },
    "/api/auth/me": {
      get: {
        tags: ["Auth"],
        summary: "Get current authenticated user",
        security: [{ bearerAuth: [] }],
        responses: {
          "200": {
            description: "Current user",
            content: {
              "application/json": {
                schema: {
                  allOf: [
                    { $ref: "#/components/schemas/ApiSuccess" },
                    {
                      properties: {
                        data: { $ref: "#/components/schemas/User" },
                      },
                    },
                  ],
                },
              },
            },
          },
          "401": { $ref: "#/components/responses/Unauthorized" },
          "403": { description: "Account is disabled" },
          "404": { description: "User not found" },
          "500": { $ref: "#/components/responses/InternalError" },
        },
      },
    },

    // ── User (additional) ─────────────────────────────────
    "/api/user/account": {
      delete: {
        tags: ["User"],
        summary: "Delete user account",
        responses: {
          "200": { description: "Account deleted" },
          "401": { description: "Unauthorized" },
        },
      },
    },
    "/api/user/site-visits/{id}": {
      put: {
        tags: ["User"],
        summary: "Update site visit status",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["status"],
                properties: {
                  status: { $ref: "#/components/schemas/SiteVisitStatus" },
                },
              },
            },
          },
        },
        responses: {
          "200": { description: "Site visit updated" },
          "404": { description: "Not found" },
        },
      },
      delete: {
        tags: ["User"],
        summary: "Cancel / delete a site visit",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "200": { description: "Site visit cancelled" },
          "404": { description: "Not found" },
        },
      },
    },

    // ── Listings (public) ─────────────────────────────────
    "/api/listings": {
      get: {
        tags: ["Listings"],
        summary: "Browse all listings",
        security: [],
        parameters: [
          { name: "page", in: "query", schema: { type: "integer" } },
          { name: "limit", in: "query", schema: { type: "integer" } },
          { name: "purpose", in: "query", schema: { type: "string" } },
          { name: "city", in: "query", schema: { type: "string" } },
          { name: "price_min", in: "query", schema: { type: "number" } },
          { name: "price_max", in: "query", schema: { type: "number" } },
          { name: "bhk", in: "query", schema: { type: "integer" } },
          { name: "type", in: "query", schema: { type: "string" } },
        ],
        responses: {
          "200": {
            description: "Paginated listings",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/PaginatedResponse" },
              },
            },
          },
        },
      },
      post: {
        tags: ["Listings"],
        summary: "Create a listing",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: { $ref: "#/components/schemas/Listing" },
            },
          },
        },
        responses: {
          "201": {
            description: "Listing created",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/Listing" },
              },
            },
          },
        },
      },
    },
    "/api/listings/{id}": {
      get: {
        tags: ["Listings"],
        summary: "Get listing details",
        security: [],
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "200": {
            description: "Listing",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/Listing" },
              },
            },
          },
          "404": { description: "Not found" },
        },
      },
      put: {
        tags: ["Listings"],
        summary: "Update a listing",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          content: {
            "application/json": {
              schema: { $ref: "#/components/schemas/Listing" },
            },
          },
        },
        responses: {
          "200": { description: "Listing updated" },
          "404": { description: "Not found" },
        },
      },
      delete: {
        tags: ["Listings"],
        summary: "Delete a listing",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "200": { description: "Listing deleted" },
          "404": { description: "Not found" },
        },
      },
    },
    "/api/listings/{id}/status": {
      patch: {
        tags: ["Listings"],
        summary: "Update listing status (active / sold / rented)",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["status"],
                properties: {
                  status: { $ref: "#/components/schemas/ListingStatus" },
                },
              },
            },
          },
        },
        responses: {
          "200": { description: "Status updated" },
          "404": { description: "Not found" },
        },
      },
    },
    "/api/listings/media/{mediaId}": {
      delete: {
        tags: ["Listings"],
        summary: "Delete listing media",
        parameters: [
          {
            name: "mediaId",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "200": { description: "Media deleted" },
          "404": { description: "Not found" },
        },
      },
    },

    // ── Search (additional) ───────────────────────────────
    "/api/search/map": {
      get: {
        tags: ["Search"],
        summary: "Get listings for map view with coordinates",
        security: [],
        parameters: [
          { name: "city", in: "query", schema: { type: "string" } },
          { name: "lat", in: "query", schema: { type: "number" } },
          { name: "lng", in: "query", schema: { type: "number" } },
          { name: "radius", in: "query", schema: { type: "number" }, description: "Radius in km" },
        ],
        responses: {
          "200": {
            description: "Map pin listings",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: {
                    type: "object",
                    properties: {
                      id: { type: "string", format: "uuid" },
                      lat: { type: "number" },
                      lng: { type: "number" },
                      price: { type: "number" },
                      purpose: { $ref: "#/components/schemas/ListingPurpose" },
                    },
                  },
                },
              },
            },
          },
        },
      },
    },

    // ── Contact / Leads ───────────────────────────────────
    "/api/contact/reveal/{listingId}": {
      post: {
        tags: ["Contact"],
        summary: "Reveal owner contact for a listing",
        parameters: [
          {
            name: "listingId",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "200": {
            description: "Contact details revealed",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/ContactEvent" },
              },
            },
          },
        },
      },
    },
    "/api/contact/request": {
      post: {
        tags: ["Contact"],
        summary: "Send a contact / enquiry request",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["listingId", "message"],
                properties: {
                  listingId: { type: "string", format: "uuid" },
                  message: { type: "string" },
                },
              },
            },
          },
        },
        responses: {
          "201": { description: "Request sent" },
        },
      },
    },
    "/api/contact/history": {
      get: {
        tags: ["Contact"],
        summary: "Get contact / enquiry history",
        parameters: [
          { name: "page", in: "query", schema: { type: "integer" } },
          { name: "limit", in: "query", schema: { type: "integer" } },
        ],
        responses: {
          "200": {
            description: "Contact history",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: { $ref: "#/components/schemas/ContactEvent" },
                },
              },
            },
          },
        },
      },
    },

    // ── Chat (additional) ─────────────────────────────────
    "/api/chat/conversations": {
      get: {
        tags: ["Chat"],
        summary: "Get all conversations for current user",
        parameters: [
          { name: "page", in: "query", schema: { type: "integer" } },
          { name: "limit", in: "query", schema: { type: "integer" } },
        ],
        responses: {
          "200": {
            description: "Conversations list",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/PaginatedResponse" },
              },
            },
          },
        },
      },
    },
    "/api/chat/upload-media": {
      post: {
        tags: ["Chat"],
        summary: "Upload media for chat",
        requestBody: {
          required: true,
          content: {
            "multipart/form-data": {
              schema: {
                type: "object",
                required: ["file"],
                properties: {
                  file: { type: "string", format: "binary" },
                  roomId: { type: "string", format: "uuid" },
                },
              },
            },
          },
        },
        responses: {
          "200": {
            description: "Media uploaded",
            content: {
              "application/json": {
                schema: {
                  type: "object",
                  properties: { url: { type: "string" } },
                },
              },
            },
          },
        },
      },
    },

    // ── Notifications (additional) ────────────────────────
    "/api/notifications/{id}": {
      delete: {
        tags: ["Notifications"],
        summary: "Delete a notification",
        security: [{ bearerAuth: [] }],
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
            description: "Notification ID",
          },
        ],
        responses: {
          "200": {
            description: "Notification deleted",
            content: {
              "application/json": {
                schema: {
                  type: "object",
                  properties: {
                    success: { type: "boolean" },
                    message: { type: "string" },
                  },
                },
              },
            },
          },
          "401": { description: "Unauthorized" },
          "404": { description: "Notification not found" },
        },
      },
    },

    // ── Reviews ───────────────────────────────────────────
    "/api/reviews": {
      post: {
        tags: ["Reviews"],
        summary: "Post a review",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["listingId", "revieweeId", "rating", "body"],
                properties: {
                  listingId: { type: "string", format: "uuid" },
                  revieweeId: { type: "string", format: "uuid" },
                  rating: { type: "integer", minimum: 1, maximum: 5 },
                  body: { type: "string" },
                },
              },
            },
          },
        },
        responses: {
          "201": {
            description: "Review created",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/Review" },
              },
            },
          },
        },
      },
    },
    "/api/reviews/listing/{listingId}": {
      get: {
        tags: ["Reviews"],
        summary: "Get reviews for a listing",
        security: [],
        parameters: [
          {
            name: "listingId",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
          { name: "page", in: "query", schema: { type: "integer" } },
          { name: "limit", in: "query", schema: { type: "integer" } },
        ],
        responses: {
          "200": {
            description: "Reviews",
            content: {
              "application/json": {
                schema: {
                  type: "array",
                  items: { $ref: "#/components/schemas/Review" },
                },
              },
            },
          },
        },
      },
    },
    "/api/reviews/{id}": {
      put: {
        tags: ["Reviews"],
        summary: "Update a review",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: {
                  rating: { type: "integer", minimum: 1, maximum: 5 },
                  body: { type: "string" },
                },
              },
            },
          },
        },
        responses: {
          "200": { description: "Review updated" },
          "403": { description: "Not your review" },
        },
      },
      delete: {
        tags: ["Reviews"],
        summary: "Delete a review",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "200": { description: "Review deleted" },
          "403": { description: "Not your review" },
        },
      },
    },

    // ── Company (additional) ──────────────────────────────
    "/api/company/projects/{id}": {
      get: {
        tags: ["Company"],
        summary: "Get project details",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "200": {
            description: "Project details",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/Project" },
              },
            },
          },
          "404": { description: "Not found" },
        },
      },
      put: {
        tags: ["Company"],
        summary: "Update a project",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: {
                  name: { type: "string" },
                  description: { type: "string" },
                  launchDate: { type: "string", format: "date-time" },
                  phase: { type: "string" },
                  status: { $ref: "#/components/schemas/ProjectStatus" },
                },
              },
            },
          },
        },
        responses: {
          "200": { description: "Project updated" },
          "404": { description: "Not found" },
        },
      },
    },
    "/api/company/projects/{id}/units/{unitId}": {
      put: {
        tags: ["Company"],
        summary: "Update a unit",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
          {
            name: "unitId",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: {
                  name: { type: "string" },
                  bhk: { type: "integer" },
                  area: { type: "number" },
                  price: { type: "number" },
                  floor: { type: "integer" },
                  status: { $ref: "#/components/schemas/ListingStatus" },
                },
              },
            },
          },
        },
        responses: {
          "200": { description: "Unit updated" },
          "404": { description: "Not found" },
        },
      },
    },

    // ── Leads (global CRM) ────────────────────────────────
    "/api/leads/assign": {
      post: {
        tags: ["Leads"],
        summary: "Assign a lead to an agent",
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["leadId", "agentId"],
                properties: {
                  leadId: { type: "string", format: "uuid" },
                  agentId: { type: "string", format: "uuid" },
                },
              },
            },
          },
        },
        responses: {
          "200": { description: "Lead assigned" },
          "404": { description: "Lead or agent not found" },
        },
      },
    },
    "/api/leads/{id}/status": {
      put: {
        tags: ["Leads"],
        summary: "Update lead status",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          required: true,
          content: {
            "application/json": {
              schema: {
                type: "object",
                required: ["status"],
                properties: {
                  status: { $ref: "#/components/schemas/LeadStatus" },
                },
              },
            },
          },
        },
        responses: {
          "200": { description: "Lead status updated" },
          "404": { description: "Not found" },
        },
      },
    },

    // ── Admin (additional) ────────────────────────────────
    "/api/admin/dashboard": {
      get: {
        tags: ["Admin"],
        summary: "Admin dashboard overview",
        responses: {
          "200": {
            description: "Dashboard stats",
            content: {
              "application/json": {
                schema: {
                  type: "object",
                  properties: {
                    totalUsers: { type: "integer" },
                    totalListings: { type: "integer" },
                    pendingModeration: { type: "integer" },
                  },
                },
              },
            },
          },
        },
      },
    },
    "/api/admin/listings": {
      get: {
        tags: ["Admin"],
        summary: "Get all listings for admin review",
        parameters: [
          { name: "page", in: "query", schema: { type: "integer" } },
          { name: "limit", in: "query", schema: { type: "integer" } },
          { name: "status", in: "query", schema: { type: "string" } },
        ],
        responses: {
          "200": {
            description: "All listings",
            content: {
              "application/json": {
                schema: { $ref: "#/components/schemas/PaginatedResponse" },
              },
            },
          },
        },
      },
    },
    "/api/admin/listings/{id}/approve": {
      put: {
        tags: ["Admin"],
        summary: "Approve a listing",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        responses: {
          "200": { description: "Listing approved" },
          "404": { description: "Not found" },
        },
      },
    },
    "/api/admin/listings/{id}/reject": {
      put: {
        tags: ["Admin"],
        summary: "Reject a listing",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: { reason: { type: "string" } },
              },
            },
          },
        },
        responses: {
          "200": { description: "Listing rejected" },
          "404": { description: "Not found" },
        },
      },
    },
    "/api/admin/reports/{id}/resolve": {
      put: {
        tags: ["Admin"],
        summary: "Resolve a user report",
        parameters: [
          {
            name: "id",
            in: "path",
            required: true,
            schema: { type: "string", format: "uuid" },
          },
        ],
        requestBody: {
          content: {
            "application/json": {
              schema: {
                type: "object",
                properties: { note: { type: "string" } },
              },
            },
          },
        },
        responses: {
          "200": { description: "Report resolved" },
          "404": { description: "Not found" },
        },
      },
    },

    // ── System ────────────────────────────────────────────
    "/api/metrics": {
      get: {
        tags: ["System"],
        summary: "Platform metrics (Prometheus-style)",
        responses: {
          "200": { description: "Metrics output" },
        },
      },
    },

    // ── Uploads ───────────────────────────────────────────
    "/api/upload/image": {
      post: {
        tags: ["Uploads"],
        summary: "Upload an image",
        requestBody: {
          required: true,
          content: {
            "multipart/form-data": {
              schema: {
                type: "object",
                required: ["file"],
                properties: { file: { type: "string", format: "binary" } },
              },
            },
          },
        },
        responses: {
          "200": {
            description: "Image uploaded",
            content: {
              "application/json": {
                schema: {
                  type: "object",
                  properties: { url: { type: "string" } },
                },
              },
            },
          },
        },
      },
    },
    "/api/upload/video": {
      post: {
        tags: ["Uploads"],
        summary: "Upload a video",
        requestBody: {
          required: true,
          content: {
            "multipart/form-data": {
              schema: {
                type: "object",
                required: ["file"],
                properties: { file: { type: "string", format: "binary" } },
              },
            },
          },
        },
        responses: {
          "200": {
            description: "Video uploaded",
            content: {
              "application/json": {
                schema: {
                  type: "object",
                  properties: { url: { type: "string" } },
                },
              },
            },
          },
        },
      },
    },
    "/api/upload/document": {
      post: {
        tags: ["Uploads"],
        summary: "Upload a document",
        requestBody: {
          required: true,
          content: {
            "multipart/form-data": {
              schema: {
                type: "object",
                required: ["file"],
                properties: { file: { type: "string", format: "binary" } },
              },
            },
          },
        },
        responses: {
          "200": {
            description: "Document uploaded",
            content: {
              "application/json": {
                schema: {
                  type: "object",
                  properties: { url: { type: "string" } },
                },
              },
            },
          },
        },
      },
    },

    // ── Internal / Cron ───────────────────────────────────
    "/api/internal/cron/expire-listings": {
      post: {
        tags: ["Internal"],
        summary: "Cron: expire inactive listings",
        security: [{ bearerAuth: [] }],
        responses: { "200": { description: "Listings expired" } },
      },
    },
    "/api/internal/cron/send-reminders": {
      post: {
        tags: ["Internal"],
        summary: "Cron: send site-visit reminders",
        security: [{ bearerAuth: [] }],
        responses: { "200": { description: "Reminders sent" } },
      },
    },
    "/api/internal/cron/generate-reports": {
      post: {
        tags: ["Internal"],
        summary: "Cron: generate platform reports",
        security: [{ bearerAuth: [] }],
        responses: { "200": { description: "Reports generated" } },
      },
    },
  },
};

export function getSwaggerSpec(): object {
  return spec;
}
