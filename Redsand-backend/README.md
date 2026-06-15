# Redsand — Real Estate Platform Backend

> A production-grade backend for a full-stack real estate marketplace built with **Next.js 15 App Router**, **TypeScript**, **PostgreSQL (Prisma)**, **MongoDB**, **Redis**, and **Elasticsearch**. Supports multi-role users, property listings, real-time chat, dual payments (Stripe + Razorpay), KYC, lead management, document generation, and multi-channel notifications.


---

## Table of Contents

1. [Project Overview](#1-project-overview)
2. [Architecture Overview](#2-architecture-overview)
3. [Tech Stack](#3-tech-stack)
4. [Project Structure](#4-project-structure)
5. [Database Schema](#5-database-schema)
6. [API Reference](#6-api-reference)
7. [User Roles & Access Control](#7-user-roles--access-control)
8. [Environment Variables](#8-environment-variables)
9. [Local Development Setup](#9-local-development-setup)
10. [Docker Setup](#10-docker-setup)
    - [Option A — Dev Mode (infra only)](#option-a--dev-mode-infra-only)
    - [Option B — Full Production Stack](#option-b--full-production-stack)
    - [Useful Docker Commands](#useful-docker-commands)
    - [Container Overview](#container-overview)
    - [Port Reference](#port-reference)
11. [Kubernetes Setup](#11-kubernetes-setup)
    - [What Gets Deployed](#what-gets-deployed)
    - [Directory Structure](#directory-structure)
    - [Prerequisites](#prerequisites)
    - [Run Locally with minikube](#run-locally-with-minikube)
    - [Run with Docker Desktop Kubernetes](#run-with-docker-desktop-kubernetes)
    - [Run on a Cloud Cluster (EKS/GKE/AKS)](#run-on-a-cloud-cluster-eksgkeaks)
    - [Full End-to-End Quick Start](#full-end-to-end--copy-paste-quick-start)
    - [Verify the Deployment](#verify-the-deployment)
    - [Useful kubectl Commands](#useful-kubectl-commands)
    - [Common Issues & Fixes](#common-issues--fixes)
    - [Teardown](#teardown)
    - [Production Kubernetes Checklist](#production-kubernetes-checklist)
12. [Database Migrations](#12-database-migrations)
13. [Authentication Flow](#13-authentication-flow)
14. [Payment Integration](#14-payment-integration)
15. [Notification System](#15-notification-system)
16. [Real-time Chat](#16-real-time-chat)
17. [Search & Indexing](#17-search--indexing)
18. [Background Jobs & Cron](#18-background-jobs--cron)
19. [API Documentation (Swagger)](#19-api-documentation-swagger)
20. [Testing](#20-testing)
    - [Test Structure](#test-structure)
    - [Running Tests](#running-tests)
    - [Unit Tests](#unit-tests)
    - [Integration Tests](#integration-tests)
    - [Coverage Report](#coverage-report)
21. [NPM Scripts Reference](#21-npm-scripts-reference)
22. [Deployment Guide](#22-deployment-guide)
23. [Contributing Guidelines](#23-contributing-guidelines)

---

## 1. Project Overview

**Redsand** is a comprehensive real estate marketplace platform that connects property **Owners**, **Sellers/Agents**, **Buyers/Tenants**, and **Builders/Companies** through a unified system with:

- Property listing creation, media upload, and visibility boosting
- Dual payment gateway — Razorpay (India) and Stripe (Global)
- Subscription-based plan tiers (FREE / BASIC / PRO / ENTERPRISE)
- Real-time chat between buyers and owners/sellers
- Lead tracking with HOT/WARM/COLD scoring and pipeline management
- Site visit scheduling and PDF agreement generation
- KYC identity verification workflow
- Multi-channel notifications (Email, SMS, WhatsApp, Push, In-App)
- Elasticsearch-powered full-text property search with map view
- Admin moderation queue, feature flags, and full audit logging

---

## 2. Architecture Overview

```
┌─────────────────────────────────────────────────────────────────┐
│                        CLIENT / BROWSER                         │
│              (React 19 + Tailwind CSS + Radix UI)               │
└───────────────────────────┬─────────────────────────────────────┘
                            │ HTTP / WebSocket
┌───────────────────────────▼─────────────────────────────────────┐
│                    NEXT.JS 15 APP SERVER                        │
│         (App Router · API Routes · Middleware · SSR)            │
│                                                                 │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────────────┐  │
│  │  Auth    │ │ Listings │ │ Payments │ │  Notifications   │  │
│  │ Module   │ │  Module  │ │  Module  │ │     Module       │  │
│  └──────────┘ └──────────┘ └──────────┘ └──────────────────┘  │
│  ┌──────────┐ ┌──────────┐ ┌──────────┐ ┌──────────────────┐  │
│  │  Chat    │ │  Leads   │ │  Search  │ │    Documents     │  │
│  │ Module   │ │  Module  │ │  Module  │ │     Module       │  │
│  └──────────┘ └──────────┘ └──────────┘ └──────────────────┘  │
│  ┌──────────┐ ┌──────────┐ ┌──────────────────────────────┐   │
│  │  Admin   │ │ Company  │ │       User / Owner / Seller  │   │
│  │  Module  │ │  Module  │ │           Modules            │   │
│  └──────────┘ └──────────┘ └──────────────────────────────┘   │
└───────┬──────────┬──────────┬──────────┬───────────────────────┘
        │          │          │          │
   ┌────▼───┐ ┌───▼────┐ ┌──▼─────┐ ┌──▼──────────────┐
   │Postgres│ │MongoDB │ │ Redis  │ │ Elasticsearch   │
   │  (ORM) │ │ (Chat) │ │(Cache/ │ │  (Full-text     │
   │ Prisma │ │Mongoose│ │ Queue) │ │   Search)       │
   └────────┘ └────────┘ └────────┘ └─────────────────┘
```

---

## 3. Tech Stack

| Layer | Technology |
|---|---|
| Framework | Next.js 15 (App Router) |
| Language | TypeScript |
| Primary DB | PostgreSQL via Prisma ORM |
| Chat DB | MongoDB via Mongoose |
| Cache / Queue | Redis via ioredis + BullMQ |
| Search | Elasticsearch |
| Auth | JWT + Passport.js + Google OAuth |
| Payments | Stripe + Razorpay |
| Notifications | Nodemailer · Twilio · Firebase Admin SDK · Socket.io |
| Documents | Puppeteer (PDF generation) |
| Validation | Zod |
| Logging | Winston |
| API Docs | Swagger / OpenAPI 3.0 |
| Scheduled Jobs | node-cron + BullMQ |
| Containerisation | Docker + Docker Compose |
| Orchestration | Kubernetes (Kustomize overlays) |

---

## 4. Project Structure

```
src/
├── app/
│   ├── api/                    # All Next.js API route handlers
│   │   ├── auth/               # Authentication endpoints
│   │   ├── user/               # User profile, KYC, saved listings, visits
│   │   ├── listings/           # Public listing browse/CRUD
│   │   ├── owner/              # Owner-specific listing management
│   │   ├── seller/             # Seller/Agent module
│   │   ├── company/            # Builder/Company module
│   │   ├── search/             # Search, suggestions, map
│   │   ├── contact/            # Contact reveal and enquiry
│   │   ├── chat/               # Chat rooms, messages, media
│   │   ├── notifications/      # Notification CRUD
│   │   ├── payments/           # Payment processing + webhooks
│   │   ├── subscriptions/      # Subscription plans
│   │   ├── documents/          # Document generation and signing
│   │   ├── reviews/            # Property reviews
│   │   ├── leads/              # Global leads CRM
│   │   ├── boosts/             # Listing boost history
│   │   ├── admin/              # Admin panel
│   │   ├── upload/             # Media/document uploads
│   │   ├── internal/cron/      # Internal cron job triggers
│   │   ├── health/             # Health check (used by k8s probes)
│   │   ├── metrics/            # Platform metrics
│   │   └── docs/               # Swagger spec endpoint
│   └── api-docs/               # Swagger UI page
│
├── modules/                    # Business logic (service + schema + types)
│   ├── auth/
│   ├── user/
│   ├── owner/
│   ├── seller/
│   ├── company/
│   ├── chat/
│   ├── documents/
│   ├── notifications/
│   ├── payments/
│   ├── search/
│   └── admin/
│
├── middleware/
│   ├── auth.ts                 # JWT verification
│   ├── rbac.ts                 # Role-based access control
│   ├── rateLimit.ts            # Rate limiting
│   └── errorHandler.ts         # Global error handler
│
├── utils/
│   ├── jwt.ts
│   ├── otp.ts
│   ├── response.ts
│   └── upload.ts
│
├── config/
│   ├── database.ts
│   ├── env.ts
│   └── index.ts
│
├── lib/
│   └── swagger.ts              # Full OpenAPI 3.0 spec
│
├── constants/
│   ├── roles.ts
│   └── errors.ts
│
└── cron/
    └── index.ts

k8s/                            # Kubernetes manifests (Kustomize)
├── deploy.sh                   # Build / apply / secrets helper
├── base/                       # Base manifests (all environments)
│   ├── kustomization.yaml
│   ├── namespace.yaml
│   ├── configmap.yaml
│   ├── secret.yaml
│   ├── postgres.yaml
│   ├── redis.yaml
│   ├── mongodb.yaml
│   ├── elasticsearch.yaml
│   ├── migrate-job.yaml
│   ├── app-deployment.yaml
│   └── ingress.yaml
└── overlays/
    ├── dev/kustomization.yaml  # Dev overrides (single replicas, dev domain)
    └── prod/kustomization.yaml # Prod overrides (HA, TLS, larger storage)
```

---

## 5. Database Schema

### Core Models (PostgreSQL / Prisma)

| Model | Description |
|---|---|
| User | Base user — all roles, KYC status, plan tier |
| Listing | Property listings (RENT / SALE) |
| ListingMedia | Images, videos, documents per listing |
| ListingBoost | Boost/promotion records |
| Owner | Owner profile (extends User) |
| Seller | Seller/Agent profile |
| Company | Builder/Company profile |
| Lead | Sales leads with HOT/WARM/COLD scoring |
| SiteVisit | Scheduled property visits |
| Agreement | Rent / Sale agreements |
| Document | Generated PDF documents |
| Payment | Payment records (Stripe + Razorpay) |
| Subscription | Active plan subscriptions |
| Notification | Multi-channel notifications |
| AuditLog | Full action audit trail |
| ModerationQueue | Content moderation tasks |
| FeatureFlag | Runtime feature toggles |
| UserBlock | Block relationships (chat) |
| KycDocument | KYC identity documents |
| Review | Property reviews |
| ContactEvent | Contact reveal / enquiry log |
| MaintenanceTicket | Support tickets |

### Chat Models (MongoDB / Mongoose)

| Model | Description |
|---|---|
| ChatRoom | Direct or group conversation rooms |
| Message | Individual chat messages |

---

## 6. API Reference

### Base URL

```
/api/v1        (production)
/api           (local development)
```

### Authentication

All protected routes require:

```
Authorization: Bearer <access_token>
```

### User Roles

| Role | Description |
|---|---|
| `USER` | Buyer / Tenant |
| `OWNER` | Property owner |
| `SELLER` | Agent / Broker |
| `COMPANY` | Builder / Developer |
| `ADMIN` | Platform administrator |

### Pagination

All list endpoints support:

```
?page=1&limit=10
```

### Filtering (Listings / Search)

```
?city=chennai&price_min=5000&price_max=50000&bhk=2&purpose=RENT&type=APARTMENT
```

---

### Auth Module

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `POST` | `/api/auth/register` | Register a new user | Public |
| `POST` | `/api/auth/login` | Login with email + password | Public |
| `POST` | `/api/auth/google` | Google OAuth login / register | Public |
| `POST` | `/api/auth/send-otp` | Send OTP to phone | Public |
| `POST` | `/api/auth/resend-otp` | Resend OTP | Public |
| `POST` | `/api/auth/verify-otp` | Verify OTP code | Public |
| `POST` | `/api/auth/refresh` | Refresh access token | Public |
| `POST` | `/api/auth/logout` | Logout current session | Bearer |
| `GET` | `/api/auth/me` | Get current authenticated user | Bearer |

---

### User / Profile

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `GET` | `/api/user` | Get own profile | Bearer |
| `GET` | `/api/user/profile` | Get profile details | Bearer |
| `PATCH` | `/api/user/profile` | Update profile | Bearer |
| `DELETE` | `/api/user/account` | Delete account permanently | Bearer |
| `GET` | `/api/user/kyc` | Get KYC status | Bearer |
| `POST` | `/api/user/kyc` | Submit KYC documents | Bearer |
| `GET` | `/api/user/saved-listings` | Get saved / shortlisted listings | Bearer |
| `POST` | `/api/user/saved-listings` | Save a listing | Bearer |
| `DELETE` | `/api/user/saved-listings/:listingId` | Remove saved listing | Bearer |
| `GET` | `/api/user/site-visits` | Get scheduled site visits | Bearer |
| `POST` | `/api/user/site-visits` | Schedule a site visit | Bearer |
| `PUT` | `/api/user/site-visits/:id` | Update site visit status | Bearer |
| `DELETE` | `/api/user/site-visits/:id` | Cancel a site visit | Bearer |

---

### Listings — Public

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `GET` | `/api/listings` | Browse all listings (with filters) | Public |
| `POST` | `/api/listings` | Create a listing | Bearer |
| `GET` | `/api/listings/:id` | Get listing details | Public |
| `PUT` | `/api/listings/:id` | Update a listing | Bearer |
| `DELETE` | `/api/listings/:id` | Delete a listing | Bearer |
| `PATCH` | `/api/listings/:id/status` | Change status (active/sold/rented) | Bearer |
| `DELETE` | `/api/listings/media/:mediaId` | Delete listing media | Bearer |

---

### Owner Module

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `GET` | `/api/owner` | Get owner profile | Bearer (OWNER) |
| `GET` | `/api/owner/listings` | List all owner listings | Bearer (OWNER) |
| `POST` | `/api/owner/listings` | Create a listing | Bearer (OWNER) |
| `GET` | `/api/owner/listings/:id` | Get listing details | Bearer (OWNER) |
| `PATCH` | `/api/owner/listings/:id` | Update a listing | Bearer (OWNER) |
| `DELETE` | `/api/owner/listings/:id` | Delete a listing | Bearer (OWNER) |
| `POST` | `/api/owner/listings/:id/media` | Upload listing media | Bearer (OWNER) |
| `DELETE` | `/api/owner/listings/:id/media/:mediaId` | Delete listing media | Bearer (OWNER) |
| `POST` | `/api/owner/listings/:id/boost` | Boost listing visibility | Bearer (OWNER) |
| `GET` | `/api/owner/interests` | Get buyer interests / leads | Bearer (OWNER) |
| `GET` | `/api/owner/analytics` | Get listing analytics | Bearer (OWNER) |

---

### Seller / Agent Module

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `GET` | `/api/seller` | Get seller profile | Bearer (SELLER) |
| `GET` | `/api/seller/listings` | List seller properties | Bearer (SELLER) |
| `POST` | `/api/seller/listings` | Create a listing | Bearer (SELLER) |
| `GET` | `/api/seller/listings/:id` | Get listing details | Bearer (SELLER) |
| `PATCH` | `/api/seller/listings/:id` | Update a listing | Bearer (SELLER) |
| `DELETE` | `/api/seller/listings/:id` | Delete a listing | Bearer (SELLER) |
| `POST` | `/api/seller/listings/:id/media` | Upload listing media | Bearer (SELLER) |
| `DELETE` | `/api/seller/listings/:id/media/:mediaId` | Delete listing media | Bearer (SELLER) |
| `GET` | `/api/seller/leads` | Get sales leads | Bearer (SELLER) |
| `POST` | `/api/seller/leads/:id/counter-offer` | Send a counter offer | Bearer (SELLER) |
| `GET` | `/api/seller/analytics` | Get sales analytics | Bearer (SELLER) |

---

### Company / Builder Module

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `GET` | `/api/company` | Get company profile | Bearer (COMPANY) |
| `POST` | `/api/company` | Register company | Bearer (COMPANY) |
| `PUT` | `/api/company` | Update company profile | Bearer (COMPANY) |
| `GET` | `/api/company/projects` | List all projects | Bearer (COMPANY) |
| `POST` | `/api/company/projects` | Create a project | Bearer (COMPANY) |
| `GET` | `/api/company/projects/:id` | Get project details | Bearer (COMPANY) |
| `PUT` | `/api/company/projects/:id` | Update a project | Bearer (COMPANY) |
| `GET` | `/api/company/projects/:id/units` | List units in a project | Bearer (COMPANY) |
| `POST` | `/api/company/projects/:id/units` | Add a unit | Bearer (COMPANY) |
| `PUT` | `/api/company/projects/:id/units/:unitId` | Update a unit | Bearer (COMPANY) |
| `GET` | `/api/company/agents` | List agents | Bearer (COMPANY) |
| `POST` | `/api/company/agents` | Add an agent | Bearer (COMPANY) |
| `GET` | `/api/company/agents/:id` | Get agent details | Bearer (COMPANY) |
| `GET` | `/api/company/leads` | Get company leads | Bearer (COMPANY) |
| `POST` | `/api/company/leads/:id/assign` | Assign lead to agent | Bearer (COMPANY) |
| `POST` | `/api/company/bulk-import` | Bulk import leads | Bearer (COMPANY) |
| `GET` | `/api/company/analytics` | Get company analytics | Bearer (COMPANY) |

---

### Search & Discovery

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `GET` | `/api/search` | Full-text search listings | Public |
| `GET` | `/api/search/suggestions` | Autocomplete suggestions | Public |
| `GET` | `/api/search/map` | Listings for map view (lat/lng) | Public |

**Search query params:**

```
?q=2bhk+chennai&city=chennai&purpose=RENT&bhk=2
&price_min=10000&price_max=30000&type=APARTMENT
&lat=13.0827&lng=80.2707&radius=5
```

---

### Contact / Enquiry

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `POST` | `/api/contact/reveal/:listingId` | Reveal owner contact details | Bearer |
| `POST` | `/api/contact/request` | Send an enquiry request | Bearer |
| `GET` | `/api/contact/history` | Get contact / enquiry history | Bearer |

---

### Chat

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `GET` | `/api/chat/conversations` | Get all conversations | Bearer |
| `GET` | `/api/chat/rooms` | List chat rooms | Bearer |
| `POST` | `/api/chat/rooms` | Create a chat room | Bearer |
| `GET` | `/api/chat/rooms/:roomId` | Get room details | Bearer |
| `GET` | `/api/chat/rooms/:roomId/messages` | Get messages | Bearer |
| `POST` | `/api/chat/rooms/:roomId/messages` | Send a message | Bearer |
| `POST` | `/api/chat/rooms/:roomId/read` | Mark messages as read | Bearer |
| `POST` | `/api/chat/upload-media` | Upload chat media | Bearer |
| `POST` | `/api/chat/block` | Block a user | Bearer |
| `DELETE` | `/api/chat/block/:userId` | Unblock a user | Bearer |

> Real-time messaging is handled via **Socket.io**. REST endpoints are available as a fallback.

---

### Notifications

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `GET` | `/api/notifications` | Get all notifications | Bearer |
| `GET` | `/api/notifications/history` | Notification history (paginated) | Bearer |
| `POST` | `/api/notifications/:id/read` | Mark notification as read | Bearer |
| `POST` | `/api/notifications/read-all` | Mark all as read | Bearer |
| `DELETE` | `/api/notifications/:id` | Delete a notification | Bearer |

---

### Payments

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `POST` | `/api/payments` | Initiate payment / create order | Bearer |
| `POST` | `/api/payments/verify` | Verify payment signature | Bearer |
| `GET` | `/api/payments/history` | Payment history | Bearer |
| `GET` | `/api/payments/orders` | Get payment orders | Bearer |
| `POST` | `/api/payments/subscription` | Create / upgrade subscription | Bearer |
| `POST` | `/api/payments/webhook/razorpay` | Razorpay webhook | Public (signed) |
| `POST` | `/api/payments/webhook/stripe` | Stripe webhook | Public (signed) |
| `POST` | `/api/payments/webhook` | Generic webhook fallback | Public (signed) |

---

### Subscriptions

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `GET` | `/api/subscriptions/plans` | List all available plans | Public |
| `GET` | `/api/subscriptions/current` | Get current user subscription | Bearer |

**Plan Tiers:** `FREE` · `BASIC` · `PRO` · `ENTERPRISE`

---

### Documents & Agreements

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `GET` | `/api/documents` | List user documents | Bearer |
| `GET` | `/api/documents/:id/download` | Download a document (PDF) | Bearer |
| `POST` | `/api/documents/:id/sign` | E-sign a document | Bearer |
| `POST` | `/api/documents/rent-agreement` | Generate rent agreement PDF | Bearer |
| `POST` | `/api/documents/sale-agreement` | Generate sale agreement PDF | Bearer |
| `GET` | `/api/documents/listing/:listingId` | Get documents for a listing | Bearer |

---

### Reviews

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `POST` | `/api/reviews` | Post a review | Bearer |
| `GET` | `/api/reviews/listing/:listingId` | Get reviews for a listing | Public |
| `PUT` | `/api/reviews/:id` | Update own review | Bearer |
| `DELETE` | `/api/reviews/:id` | Delete own review | Bearer |

---

### Leads CRM

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `POST` | `/api/leads/assign` | Assign a lead to an agent | Bearer (COMPANY / SELLER) |
| `PUT` | `/api/leads/:id/status` | Update lead status | Bearer (COMPANY / SELLER) |

> Company leads: `GET /api/company/leads`
> Seller leads: `GET /api/seller/leads`

**Lead statuses:** `NEW` → `CONTACTED` → `SITE_VISIT` → `NEGOTIATION` → `CLOSED` / `LOST`

**Lead scores:** `HOT` · `WARM` · `COLD`

---

### Boosts / Promotion

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `POST` | `/api/owner/listings/:id/boost` | Boost a listing | Bearer (OWNER) |
| `GET` | `/api/boosts/history` | Boost history for current user | Bearer |

---

### Admin Panel

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `GET` | `/api/admin/dashboard` | Dashboard overview stats | Bearer (ADMIN) |
| `GET` | `/api/admin/users` | List all users | Bearer (ADMIN) |
| `GET` | `/api/admin/users/:id` | Get user details | Bearer (ADMIN) |
| `PATCH` | `/api/admin/users/:id` | Update user | Bearer (ADMIN) |
| `POST` | `/api/admin/users/:id/status` | Ban / verify / activate user | Bearer (ADMIN) |
| `GET` | `/api/admin/listings` | All listings for review | Bearer (ADMIN) |
| `PUT` | `/api/admin/listings/:id/approve` | Approve a listing | Bearer (ADMIN) |
| `PUT` | `/api/admin/listings/:id/reject` | Reject a listing | Bearer (ADMIN) |
| `GET` | `/api/admin/reports` | Get user-submitted reports | Bearer (ADMIN) |
| `PUT` | `/api/admin/reports/:id/resolve` | Resolve a report | Bearer (ADMIN) |
| `GET` | `/api/admin/moderation` | Moderation queue | Bearer (ADMIN) |
| `GET` | `/api/admin/feature-flags` | List feature flags | Bearer (ADMIN) |
| `GET` | `/api/admin/feature-flags/:key` | Get a feature flag | Bearer (ADMIN) |
| `PATCH` | `/api/admin/feature-flags/:key` | Update a feature flag | Bearer (ADMIN) |
| `GET` | `/api/admin/stats` | Platform statistics | Bearer (ADMIN) |
| `GET` | `/api/admin/audit-logs` | Full audit log | Bearer (ADMIN) |

---

### Uploads

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `POST` | `/api/upload/image` | Upload an image | Bearer |
| `POST` | `/api/upload/video` | Upload a video | Bearer |
| `POST` | `/api/upload/document` | Upload a document | Bearer |

All upload endpoints accept `multipart/form-data`. Response returns `{ url: string }`.

---

### System / Utilities

| Method | Endpoint | Description | Auth |
|---|---|---|---|
| `GET` | `/api/health` | Service health check (DB ping) | Public |
| `GET` | `/api/metrics` | Platform metrics | Internal |
| `GET` | `/api/docs` | Swagger JSON spec | Public |

---

### Internal / Cron

> These endpoints are triggered by scheduled cron jobs and should not be exposed publicly. Protect with a shared `INTERNAL_CRON_SECRET` header.

| Method | Endpoint | Description |
|---|---|---|
| `POST` | `/api/internal/cron/expire-listings` | Expire inactive listings |
| `POST` | `/api/internal/cron/send-reminders` | Send site-visit reminders |
| `POST` | `/api/internal/cron/generate-reports` | Generate platform reports |

---

### Complete Endpoint Summary

| Module | Endpoints |
|---|---|
| Auth | 9 |
| User / Profile | 13 |
| Listings — Public | 7 |
| Owner | 11 |
| Seller / Agent | 11 |
| Company / Builder | 17 |
| Search | 3 |
| Contact | 3 |
| Chat | 10 |
| Notifications | 5 |
| Payments | 8 |
| Subscriptions | 2 |
| Documents | 6 |
| Reviews | 4 |
| Leads CRM | 2 |
| Boosts | 2 |
| Admin Panel | 16 |
| Uploads | 3 |
| System | 3 |
| Internal / Cron | 3 |
| **Total** | **138** |

---

## 7. User Roles & Access Control

```
ADMIN
  └── Full platform access

COMPANY
  └── company/*, projects/*, units/*, agents/*, company leads, bulk-import

SELLER
  └── seller/listings/*, seller/leads/*, seller/analytics

OWNER
  └── owner/listings/*, owner/interests, owner/analytics, boosts

USER (Buyer/Tenant)
  └── listings (read), search, saved-listings, site-visits, chat, contact, reviews
```

Middleware stack per request:
1. `auth.ts` — verifies Bearer JWT
2. `rbac.ts` — checks role against route requirement
3. `rateLimit.ts` — applies per-IP and per-user rate limits

---

## 8. Environment Variables

Copy `.env.example` and fill in all values:

```bash
cp .env.example .env
```

```env
# App
NODE_ENV=development
NEXT_PUBLIC_APP_URL=http://localhost:3000

# PostgreSQL (Prisma)
DATABASE_URL=postgresql://postgres:postgres@localhost:5432/redsand?schema=public
POSTGRES_PASSWORD=postgres
POSTGRES_DB=redsand

# MongoDB (Chat)
MONGODB_URI=mongodb://localhost:27017/redsand_chat
MONGO_DB=redsand_chat

# Redis
REDIS_URL=redis://localhost:6379

# Elasticsearch
ELASTICSEARCH_URL=http://localhost:9200

# JWT
JWT_SECRET=change_me_in_production
JWT_REFRESH_SECRET=change_me_refresh_in_production
JWT_EXPIRES_IN=15m
JWT_REFRESH_EXPIRES_IN=7d

# Google OAuth
GOOGLE_CLIENT_ID=
GOOGLE_CLIENT_SECRET=
GOOGLE_CALLBACK_URL=http://localhost:3000/api/auth/google/callback

# Email (SMTP)
SMTP_HOST=smtp.mailtrap.io
SMTP_PORT=587
SMTP_USER=
SMTP_PASS=
EMAIL_FROM=noreply@redsand.com

# Twilio (SMS / WhatsApp)
TWILIO_ACCOUNT_SID=
TWILIO_AUTH_TOKEN=
TWILIO_PHONE_NUMBER=

# Firebase (Push Notifications)
FIREBASE_PROJECT_ID=
FIREBASE_PRIVATE_KEY=
FIREBASE_CLIENT_EMAIL=

# Payments
RAZORPAY_KEY_ID=
RAZORPAY_KEY_SECRET=
STRIPE_SECRET_KEY=
STRIPE_WEBHOOK_SECRET=

# AWS S3 (File Storage)
AWS_REGION=ap-south-1
AWS_ACCESS_KEY_ID=
AWS_SECRET_ACCESS_KEY=
AWS_S3_BUCKET=

# Internal Cron Secret
INTERNAL_CRON_SECRET=change_me_cron_secret
```

---

## 9. Local Development Setup

```bash
# 1. Clone the repository
git clone https://github.com/Red-sand-Group/Redsand-backend.git
cd redsand-app

# 2. Install dependencies
npm install

# 3. Copy environment file and fill in values
cp .env.example .env

# 4. Start infrastructure (PostgreSQL, MongoDB, Redis, Elasticsearch)
docker compose -f docker-compose.dev.yml up -d

# 5. Generate Prisma client
npx prisma generate

# 6. Run database migrations
npx prisma migrate dev --name init

# 7. Start the development server
npm run dev
```

App: `http://localhost:3000`
Swagger UI: `http://localhost:3000/api-docs`

---

## 10. Docker Setup

Two compose files are provided:

| File | Purpose |
|---|---|
| `docker-compose.dev.yml` | Infrastructure only (Postgres, Redis, Elasticsearch, MongoDB). Run Next.js locally with `npm run dev`. |
| `docker-compose.yml` | Full production stack — builds the Next.js app image and starts all services together. |

---

### Option A — Dev Mode (infra only)

Use this during active development. The Next.js app runs locally with hot-reload while the databases run in Docker.

```bash
# 1. Copy and configure environment
cp .env.example .env

# 2. Start all infrastructure containers
docker compose -f docker-compose.dev.yml up -d

# 3. Install dependencies
npm install

# 4. Generate Prisma client
npx prisma generate

# 5. Run database migrations
npx prisma migrate dev --name init

# 6. Start Next.js dev server (hot reload)
npm run dev
```

Stop infrastructure:

```bash
docker compose -f docker-compose.dev.yml down
```

Destroy volumes (wipes all data):

```bash
docker compose -f docker-compose.dev.yml down -v
```

---

### Option B — Full Production Stack

Builds the Next.js app inside Docker and starts everything together. Requires all environment variables to be set in `.env`.

```bash
# 1. Copy and configure environment
cp .env.example .env
# Edit .env — set all required values before proceeding

# 2. Build and start all containers
docker compose up -d --build

# 3. Run database migrations (inside the running app container)
docker compose exec app npx prisma migrate deploy

# 4. Check all services are healthy
docker compose ps
```

App will be available at: `http://localhost:3000`

Stop all containers:

```bash
docker compose down
```

Stop and remove all volumes (wipes all data):

```bash
docker compose down -v
```

---

### Useful Docker Commands

```bash
# View live logs from all containers
docker compose logs -f

# View logs from a specific service
docker compose logs -f app
docker compose logs -f postgres
docker compose logs -f elasticsearch

# Restart a single service
docker compose restart app

# Open a shell inside the app container
docker compose exec app sh

# Open a psql shell
docker compose exec postgres psql -U postgres -d redsand

# Open a Redis CLI
docker compose exec redis redis-cli

# Check container health status
docker compose ps

# Rebuild only the app image (after code changes)
docker compose up -d --build app

# Run Prisma Studio (DB GUI) inside the container
docker compose exec app npx prisma studio
```

---

### Container Overview

| Container | Image | Role |
|---|---|---|
| `redsand_app` | Built from `Dockerfile` | Next.js application server |
| `redsand_postgres` | `postgres:16-alpine` | Primary relational database |
| `redsand_redis` | `redis:7-alpine` | Cache, session store, BullMQ queues |
| `redsand_elasticsearch` | `elasticsearch:8.11.1` | Full-text property search |
| `redsand_mongodb` | `mongo:7-jammy` | Chat messages (MongoDB) |

All containers are connected on the `redsand_net` bridge network. The app container uses internal hostnames (`postgres`, `redis`, `elasticsearch`, `mongodb`) — **not** `localhost`.

---

### Port Reference

| Service | Host Port | Container Port |
|---|---|---|
| Next.js App | `3000` | `3000` |
| PostgreSQL | `5432` | `5432` |
| Redis | `6379` | `6379` |
| Elasticsearch | `9200` | `9200` |
| MongoDB | `27017` | `27017` |

> In production, only expose port `3000`. Keep all database ports internal.

---

### How the Dockerfile Works

The `Dockerfile` uses a multi-stage build for a minimal production image:

```
Stage 1 — deps     Install npm dependencies (npm ci)
Stage 2 — builder  Copy deps, run prisma generate, npm run build
Stage 3 — runner   Copy only the Next.js standalone output + static assets
```

The final image runs as a non-root user (`nextjs`), has a HEALTHCHECK on `/api/health`, and starts with:

```bash
node server.js   # Next.js standalone server
```

---

## 11. Kubernetes Setup

The `k8s/` directory contains production-ready Kubernetes manifests managed with **Kustomize**.

> **Choose your path:**
> - [Run locally with minikube](#run-locally-with-minikube) — laptop / local testing
> - [Run with Docker Desktop](#run-with-docker-desktop-kubernetes) — Mac / Windows
> - [Run on a cloud cluster](#run-on-a-cloud-cluster-eksgkeaks) — EKS / GKE / AKS

---

### What Gets Deployed

| Resource | Type | Description |
|---|---|---|
| `redsand-app` | Deployment + HPA | Next.js application (2–10 replicas, autoscales on CPU/memory) |
| `postgres` | StatefulSet | PostgreSQL 16 with 10 Gi persistent volume |
| `redis` | StatefulSet | Redis 7 with AOF persistence |
| `mongodb` | StatefulSet | MongoDB 7 for chat messages |
| `elasticsearch` | StatefulSet | Elasticsearch 8.11 for full-text search |
| `prisma-migrate` | Job | Runs `prisma migrate deploy` before the app starts |
| `redsand-ingress` | Ingress | nginx Ingress with WebSocket support |
| `redsand-config` | ConfigMap | Non-secret environment variables |
| `redsand-secret` | Secret | All sensitive credentials |

---

### Directory Structure

```
k8s/
├── deploy.sh                    # Helper script: build / apply / secrets
├── base/                        # Shared manifests (all environments inherit these)
│   ├── kustomization.yaml       # Lists all base resources
│   ├── namespace.yaml           # redsand namespace
│   ├── configmap.yaml           # NODE_ENV, DB URLs, SMTP host, etc.
│   ├── secret.yaml              # Placeholders — fill with base64 values
│   ├── postgres.yaml            # PostgreSQL StatefulSet + headless Service
│   ├── redis.yaml               # Redis StatefulSet + headless Service
│   ├── mongodb.yaml             # MongoDB StatefulSet + headless Service
│   ├── elasticsearch.yaml       # Elasticsearch StatefulSet + Service
│   ├── migrate-job.yaml         # Prisma migration Job
│   ├── app-deployment.yaml      # App Deployment + ServiceAccount + Service + HPA
│   └── ingress.yaml             # nginx Ingress (WebSocket-ready)
└── overlays/
    ├── dev/kustomization.yaml   # Dev: 1 replica, small resources, dev domain
    └── prod/kustomization.yaml  # Prod: 3 replicas min, TLS, larger storage
```

---

### Prerequisites

Install the required tools first:

```bash
# macOS — install all tools with Homebrew
brew install kubectl kustomize docker

# Verify everything is installed
kubectl version --client
kustomize version
docker --version
```

---

### Run Locally with minikube

This is the recommended path for local development and testing on your laptop.

#### 1. Install minikube

```bash
brew install minikube
```

#### 2. Start the cluster

```bash
# Start with enough resources for all 5 services
minikube start --cpus=4 --memory=6g --driver=docker
```

#### 3. Verify the cluster is ready

```bash
kubectl cluster-info
# Output: Kubernetes control plane is running at https://127.0.0.1:...

kubectl get nodes
# NAME       STATUS   ROLES           AGE   VERSION
# minikube   Ready    control-plane   ...   v1.x.x
```

#### 4. Build the Docker image inside minikube

```bash
cd /Users/a1708/Documents/Redsand-backend/redsand-app

# Point your shell's Docker to minikube's Docker daemon
# (so minikube can find the image without a registry)
eval $(minikube docker-env)

# Build the image — it goes directly into minikube
docker build -t redsand-app:latest .
```

#### 5. Fill in secrets

Open [k8s/base/secret.yaml](k8s/base/secret.yaml) and replace every `<BASE64_...>` placeholder.

Generate base64 values:

```bash
# Syntax: echo -n "your-value" | base64
echo -n "my-super-secret-jwt"       | base64
echo -n "my-postgres-password"      | base64
echo -n "sk_test_stripe_key"        | base64
```

Or use the interactive helper (asks for every key one by one):

```bash
./k8s/deploy.sh secrets
```

> Paste each output value into the matching line in `k8s/base/secret.yaml`.

#### 6. Deploy the dev overlay

```bash
kubectl apply -k k8s/overlays/dev
```

Expected output:

```
namespace/redsand created
configmap/redsand-config created
secret/redsand-secret created
statefulset.apps/postgres created
statefulset.apps/redis created
statefulset.apps/mongodb created
statefulset.apps/elasticsearch created
job.batch/prisma-migrate created
serviceaccount/redsand-app created
deployment.apps/redsand-app created
service/redsand-app created
horizontalpodautoscaler.autoscaling/redsand-app created
ingress.networking.k8s.io/redsand-ingress created
```

#### 7. Watch everything start up

```bash
kubectl get pods -n redsand -w
```

Wait until all pods show `Running` (elasticsearch takes ~60 s, app takes ~90 s):

```
NAME                            READY   STATUS    RESTARTS   AGE
elasticsearch-0                 1/1     Running   0          2m
mongodb-0                       1/1     Running   0          2m
postgres-0                      1/1     Running   0          2m
prisma-migrate-xxxxx            0/1     Completed 0          90s
redis-0                         1/1     Running   0          2m
redsand-app-xxxxxxxxx-xxxxx     1/1     Running   0          80s
```

#### 8. Access the app

```bash
# Port-forward the app service to your local port 3000
kubectl port-forward -n redsand svc/redsand-app 3000:80

# In a new terminal — test the health endpoint
curl http://localhost:3000/api/health
# → {"status":"ok","timestamp":"2026-04-15T10:00:00.000Z"}

# Open the Swagger docs in your browser
open http://localhost:3000/api-docs
```

#### minikube — stop / delete

```bash
# Stop (preserves data)
minikube stop

# Delete cluster and all data
minikube delete
```

---

### Run with Docker Desktop Kubernetes

Docker Desktop ships with a built-in single-node Kubernetes cluster — no minikube needed.

#### 1. Enable Kubernetes in Docker Desktop

1. Open **Docker Desktop**
2. Click **Settings** (gear icon) → **Kubernetes**
3. Tick **Enable Kubernetes**
4. Click **Apply & Restart** — wait ~2 minutes

#### 2. Switch kubectl context

```bash
kubectl config use-context docker-desktop

# Verify
kubectl get nodes
# NAME             STATUS   ROLES           AGE
# docker-desktop   Ready    control-plane   ...
```

#### 3. Build the image

```bash
cd /Users/a1708/Documents/Redsand-backend/redsand-app

# Docker Desktop shares the host Docker daemon — just build normally
docker build -t redsand-app:latest .
```

#### 4. Fill in secrets

```bash
# Generate base64 values and paste into k8s/base/secret.yaml
echo -n "your-jwt-secret"  | base64
echo -n "your-db-password" | base64
# ... repeat for each key
```

#### 5. Deploy

```bash
kubectl apply -k k8s/overlays/dev
```

#### 6. Watch pods start

```bash
kubectl get pods -n redsand -w
```

#### 7. Access the app

```bash
kubectl port-forward -n redsand svc/redsand-app 3000:80

curl http://localhost:3000/api/health
# → {"status":"ok","timestamp":"..."}
```

---

### Run on a Cloud Cluster (EKS/GKE/AKS)

For deploying to a real production cluster on AWS, Google Cloud, or Azure.

#### 1. Authenticate to your cloud cluster

```bash
# AWS EKS
aws eks update-kubeconfig --region ap-south-1 --name your-cluster-name

# Google GKE
gcloud container clusters get-credentials your-cluster-name --region asia-south1

# Azure AKS
az aks get-credentials --resource-group your-rg --name your-cluster-name

# Verify
kubectl get nodes
```

#### 2. Build and push the image to a registry

```bash
cd /Users/a1708/Documents/Redsand-backend/redsand-app

# GitHub Container Registry
docker build -t ghcr.io/your-org/redsand-app:latest .
docker push ghcr.io/your-org/redsand-app:latest

# OR AWS ECR
aws ecr get-login-password --region ap-south-1 | docker login --username AWS --password-stdin <account-id>.dkr.ecr.ap-south-1.amazonaws.com
docker build -t <account-id>.dkr.ecr.ap-south-1.amazonaws.com/redsand-app:latest .
docker push <account-id>.dkr.ecr.ap-south-1.amazonaws.com/redsand-app:latest
```

#### 3. Update the image in the deployment manifest

Open [k8s/base/app-deployment.yaml](k8s/base/app-deployment.yaml) and change:

```yaml
# Before
image: redsand-app:latest

# After (use your actual registry path)
image: ghcr.io/your-org/redsand-app:latest
```

Also update the migrate job image in [k8s/base/migrate-job.yaml](k8s/base/migrate-job.yaml).

#### 4. Install nginx Ingress Controller

```bash
# Generic cloud (works on EKS, GKE, AKS)
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/controller-v1.10.0/deploy/static/provider/cloud/deploy.yaml

# Wait for ingress controller pod to be Ready
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=120s
```

#### 5. Fill in production secrets

```bash
# Generate base64 for all production values
echo -n "prod-jwt-secret-here"       | base64
echo -n "prod-postgres-password"     | base64
echo -n "rzp_live_xxxxxxxxxxxx"      | base64
echo -n "sk_live_stripe_key"         | base64
# ... fill all values in k8s/base/secret.yaml
```

#### 6. Deploy the prod overlay

```bash
kubectl apply -k k8s/overlays/prod
```

#### 7. Watch the rollout

```bash
# Watch all pods
kubectl get pods -n redsand -w

# Watch app deployment specifically
kubectl rollout status deployment/redsand-app -n redsand --timeout=300s
```

#### 8. Get the external IP / hostname

```bash
kubectl get ingress -n redsand

# NAME               CLASS   HOSTS             ADDRESS           PORTS   AGE
# redsand-ingress    nginx   api.redsand.com   34.xx.xx.xx       80      2m
```

Point your domain's DNS A record to the `ADDRESS` shown above.

#### 9. Enable HTTPS with cert-manager (optional but recommended)

```bash
# Install cert-manager
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.14.4/cert-manager.yaml

# Wait for cert-manager pods
kubectl get pods -n cert-manager -w
```

Then uncomment the `tls:` block in [k8s/base/ingress.yaml](k8s/base/ingress.yaml).

---

### Full End-to-End — Copy-Paste Quick Start

**minikube (fastest local path):**

```bash
cd /Users/a1708/Documents/Redsand-backend/redsand-app

# 1. Start cluster
minikube start --cpus=4 --memory=6g --driver=docker

# 2. Build image inside minikube
eval $(minikube docker-env)
docker build -t redsand-app:latest .

# 3. Fill secrets (edit the file manually or run the helper)
./k8s/deploy.sh secrets
# — paste outputs into k8s/base/secret.yaml

# 4. Deploy
kubectl apply -k k8s/overlays/dev

# 5. Wait for all pods Running (~2-3 min)
kubectl get pods -n redsand -w

# 6. Forward port and test
kubectl port-forward -n redsand svc/redsand-app 3000:80 &
curl http://localhost:3000/api/health
open http://localhost:3000/api-docs
```

---

### Verify the Deployment

```bash
# All pods running?
kubectl get pods -n redsand

# All services up?
kubectl get svc -n redsand

# HPA (autoscaler) status
kubectl get hpa -n redsand

# Persistent volumes bound?
kubectl get pvc -n redsand

# App rollout complete?
kubectl rollout status deployment/redsand-app -n redsand
```

---

### Useful kubectl Commands

```bash
# ── Logs ──────────────────────────────────────────────────────────
# Stream live app logs
kubectl logs -n redsand -l app=redsand-app --tail=100 -f

# Logs from a specific pod
kubectl logs -n redsand <pod-name> -f

# Migration job logs
kubectl logs -n redsand -l app=prisma-migrate --tail=100

# Postgres logs
kubectl logs -n redsand postgres-0 --tail=50

# Redis logs
kubectl logs -n redsand redis-0 --tail=50

# Elasticsearch logs
kubectl logs -n redsand elasticsearch-0 --tail=50

# ── Debugging ─────────────────────────────────────────────────────
# Full pod description — shows events, errors, restart reasons
kubectl describe pod -n redsand <pod-name>

# Shell into the app container
kubectl exec -it -n redsand deployment/redsand-app -- sh

# psql inside postgres
kubectl exec -it -n redsand postgres-0 -- psql -U postgres -d redsand

# Redis CLI
kubectl exec -it -n redsand redis-0 -- redis-cli ping

# Mongo shell
kubectl exec -it -n redsand mongodb-0 -- mongosh redsand_chat

# ── Scaling ───────────────────────────────────────────────────────
# Scale app replicas manually
kubectl scale deployment/redsand-app -n redsand --replicas=5

# ── Rollouts ──────────────────────────────────────────────────────
# Deploy a new image version
kubectl set image deployment/redsand-app app=ghcr.io/your-org/redsand-app:v2 -n redsand

# Rolling restart (picks up configmap / secret changes)
kubectl rollout restart deployment/redsand-app -n redsand

# Watch rollout progress
kubectl rollout status deployment/redsand-app -n redsand

# Rollback to previous version
kubectl rollout undo deployment/redsand-app -n redsand

# ── Resource Inspection ───────────────────────────────────────────
kubectl get all -n redsand
kubectl get configmap redsand-config -n redsand -o yaml
kubectl get secret redsand-secret -n redsand -o yaml
kubectl top pods -n redsand
kubectl top nodes
```

---

### Common Issues & Fixes

| Symptom | Cause | Fix |
|---|---|---|
| `ImagePullBackOff` | Image not found in registry | Run `eval $(minikube docker-env)` before `docker build`, or push to a registry |
| `CrashLoopBackOff` on app | Missing env var or DB not ready | Check `kubectl logs -n redsand <pod>` and `kubectl describe pod -n redsand <pod>` |
| `Pending` PVC | No StorageClass | Run `kubectl get storageclass` — set `storageClassName` in PVC specs if needed |
| Elasticsearch pod stuck `Init:0/1` | `vm.max_map_count` too low | The init container sets this; ensure privileged init containers are allowed in your cluster |
| App `readiness probe failed` | DB not ready yet | Init containers wait for DBs — check if all StatefulSets are Running first |
| `403` on Ingress | Ingress controller not installed | Install nginx ingress: `kubectl apply -f https://...ingress-nginx.../deploy.yaml` |

---

### Teardown

```bash
# Remove dev overlay (keeps namespace and PVCs)
kubectl delete -k k8s/overlays/dev

# Remove prod overlay
kubectl delete -k k8s/overlays/prod

# Remove everything including ALL DATA (PVCs + namespace)
kubectl delete namespace redsand

# Stop minikube (keeps cluster, pauses it)
minikube stop

# Delete minikube cluster entirely
minikube delete
```

---

### Production Kubernetes Checklist

- [ ] Replace all `<BASE64_...>` placeholders in `k8s/base/secret.yaml`
- [ ] Update `image:` in `k8s/base/app-deployment.yaml` and `k8s/base/migrate-job.yaml` to your registry path
- [ ] Update domain in `k8s/base/ingress.yaml` from `api.redsand.com` to your real domain
- [ ] Install `nginx-ingress-controller` in your cluster
- [ ] Install `cert-manager` and uncomment the `tls:` block in `k8s/base/ingress.yaml`
- [ ] Set `imagePullPolicy: Always` and use versioned tags (not `:latest`) in production
- [ ] Use **Sealed Secrets**, **Vault**, or **External Secrets Operator** — never commit real secrets to git
- [ ] Set up cluster-level monitoring (Prometheus + Grafana or Datadog)
- [ ] Configure cluster autoscaler for managed clusters (EKS / GKE / AKS)
- [ ] Point Razorpay + Stripe webhooks to the production domain
- [ ] Configure database backups for PostgreSQL and MongoDB PVCs

---

## 12. Database Migrations

```bash
# Create and apply a new migration (dev)
npx prisma migrate dev --name <migration_name>

# Apply migrations in production (no schema changes)
npx prisma migrate deploy

# Reset database — dev only, destroys all data
npx prisma migrate reset

# Open Prisma Studio (GUI)
npx prisma studio

# Regenerate Prisma client after schema changes
npx prisma generate
```

When running via Docker (full stack), run migrations inside the container:

```bash
docker compose exec app npx prisma migrate deploy
```

When running in Kubernetes, the `prisma-migrate` Job runs automatically before the app deployment. To run it manually:

```bash
kubectl create job --from=cronjob/prisma-migrate manual-migrate -n redsand
# or re-apply the job manifest:
kubectl apply -f k8s/base/migrate-job.yaml
```

---

## 13. Authentication Flow

```
Register  →  POST /api/auth/register
              └── Hashes password (bcrypt)
              └── Creates User record
              └── Sends OTP to phone

Verify OTP  →  POST /api/auth/verify-otp
               └── Marks phone as verified
               └── Returns accessToken + refreshToken

Login  →  POST /api/auth/login
          └── Validates credentials
          └── Returns accessToken (15m) + refreshToken (7d)

Refresh  →  POST /api/auth/refresh
            └── Validates refreshToken
            └── Returns new accessToken

Google OAuth  →  POST /api/auth/google
                 └── Verifies Google ID token
                 └── Creates or finds User
                 └── Returns accessToken + refreshToken

Logout  →  POST /api/auth/logout
           └── Blacklists refreshToken in Redis
```

Token storage recommendation: Store `accessToken` in memory and `refreshToken` in an `httpOnly` cookie.

---

## 14. Payment Integration

### Razorpay Flow

```
1. POST /api/payments          → Create Razorpay order (returns orderId)
2. Client completes payment    → Razorpay SDK
3. POST /api/payments/verify   → Verify HMAC signature
4. POST /api/payments/webhook/razorpay → Webhook for async events
```

### Stripe Flow

```
1. POST /api/payments          → Create Stripe PaymentIntent
2. Client confirms payment     → Stripe.js
3. POST /api/payments/verify   → Verify payment status
4. POST /api/payments/webhook/stripe → Webhook for async events
```

### Subscription Upgrade

```
POST /api/payments/subscription
Body: { plan: "PRO", gateway: "RAZORPAY" }
```

---

## 15. Notification System

| Channel | Provider | Trigger |
|---|---|---|
| Email | Nodemailer (SMTP) | Registration, OTP, agreements |
| SMS | Twilio | OTP, site visit reminders |
| WhatsApp | Twilio WhatsApp API | Lead notifications |
| Push | Firebase Admin SDK | New messages, price drops |
| In-App | Database + Socket.io | All events |

Notifications are queued via **BullMQ** (Redis) for reliability.

---

## 16. Real-time Chat

Chat uses **Socket.io** for real-time messaging and MongoDB for message persistence.

### Socket Events

| Event | Direction | Description |
|---|---|---|
| `join_room` | Client → Server | Join a chat room |
| `send_message` | Client → Server | Send a message |
| `new_message` | Server → Client | Receive a message |
| `read_receipt` | Client → Server | Mark messages as read |
| `typing` | Client → Server | Typing indicator |
| `user_online` | Server → Client | User presence update |

REST fallback endpoints are available under `/api/chat/*` for all operations.

---

## 17. Search & Indexing

Search is powered by **Elasticsearch** with:

- Full-text search on `title`, `description`, `city`, `locality`
- Faceted filters: `purpose`, `type`, `bhk`, `furnishing`, `city`
- Price range filtering
- Geo-distance queries for map view (`/api/search/map`)
- Autocomplete suggestions (`/api/search/suggestions`)

### Index: `listings`

Key indexed fields: `title`, `description`, `city`, `locality`, `lat`, `lng`, `price`, `rent`, `bhk`, `purpose`, `type`, `status`, `isBoosted`

---

## 18. Background Jobs & Cron

| Job | Schedule | Endpoint |
|---|---|---|
| Expire inactive listings | Daily 00:00 | `POST /api/internal/cron/expire-listings` |
| Send site-visit reminders | Every 2 hours | `POST /api/internal/cron/send-reminders` |
| Generate platform reports | Weekly Sunday 01:00 | `POST /api/internal/cron/generate-reports` |

Jobs are defined in `src/cron/index.ts` using `node-cron`. Heavy tasks are offloaded to **BullMQ** queues.

---

## 19. API Documentation (Swagger)

Interactive Swagger UI:

```
http://localhost:3000/api-docs
```

Raw OpenAPI 3.0 JSON spec:

```
GET /api/docs
```

The spec covers **103 paths** and **125+ HTTP operations** across all modules.

---

## 20. Testing

The project uses **Jest** with **ts-jest** and **Supertest** for both unit and integration tests.

### Test Structure

```
src/__tests__/
├── setup.ts                        # Global test setup (env vars, console mocks)
├── tsconfig.json                   # TypeScript config used by ts-jest
│
├── helpers/
│   ├── jwt.ts                      # JWT token generation helpers
│   └── mockUser.ts                 # Shared mock user factories
│
├── unit/
│   └── api/
│       ├── auth/                   # Unit tests — Auth module
│       │   ├── login.test.ts
│       │   ├── register.test.ts
│       │   ├── logout.test.ts
│       │   ├── me.test.ts
│       │   ├── refresh.test.ts
│       │   ├── google.test.ts
│       │   ├── send-otp.test.ts
│       │   ├── resend-otp.test.ts
│       │   └── verify-otp.test.ts
│       └── user/                   # Unit tests — User module
│           ├── user.test.ts
│           ├── profile.test.ts
│           ├── account.test.ts
│           ├── kyc.test.ts
│           ├── saved-listings.test.ts
│           ├── site-visits.test.ts
│           └── site-visits-id.test.ts
│
└── integration/
    └── api/
        ├── auth/
        │   └── auth.integration.test.ts   # End-to-end auth flow tests
        └── user/
            ├── user.integration.test.ts
            └── userProfile.integration.test.ts
```

### Running Tests

#### Run all tests

```bash
npm test
```

#### Unit Tests

Unit tests mock all external dependencies (Prisma, Redis, services) and test each route handler in isolation.

```bash
# Run all unit tests
npm run test:unit

# Run unit tests for a specific module
npm run test:unit -- --testPathPattern=unit/api/auth
npm run test:unit -- --testPathPattern=unit/api/user

# Run a single unit test file
npm run test:unit -- --testPathPattern=login
```

#### Integration Tests

Integration tests exercise the full request pipeline — middleware, route handlers, and service calls — without mocking internals.

```bash
# Run all integration tests
npm run test:integration

# Run integration tests for a specific module
npm run test:integration -- --testPathPattern=integration/api/auth
npm run test:integration -- --testPathPattern=integration/api/user

# Run a single integration test file
npm run test:integration -- --testPathPattern=auth.integration
npm run test:integration -- --testPathPattern=userProfile.integration
```

#### Watch Mode (re-runs on file save)

```bash
npm run test:watch

# Watch only unit tests
npm run test:watch -- --testPathPattern=unit

# Watch only integration tests
npm run test:watch -- --testPathPattern=integration
```

### Coverage Report

```bash
# Generate coverage report (outputs to /coverage)
npm run test:coverage

# Coverage for unit tests only
npm run test:coverage -- --testPathPattern=unit

# Coverage for integration tests only
npm run test:coverage -- --testPathPattern=integration
```

Coverage results are written to `coverage/` and an HTML report is available at `coverage/lcov-report/index.html`.

### Test Setup

All tests share a global setup file at [src/__tests__/setup.ts](src/__tests__/setup.ts) that:

- Sets `JWT_SECRET` and `JWT_REFRESH_SECRET` environment variables before any module is imported
- Silences `console.error` and `console.log` noise from route handlers during test runs
- Restores all mocks after each test via `jest.restoreAllMocks()`

### Environment Variables for Tests

No `.env` file is needed for unit tests — all secrets are injected in `setup.ts`. Integration tests that connect to real services (database, Redis) require a `.env.test` file or the relevant variables set in your shell.

---

## 21. NPM Scripts Reference

```bash
npm run dev                                  # Start development server (hot reload)
npm run build                                # Build for production
npm run start                                # Start production server
npm run lint                                 # Run ESLint
npm run test                                 # Run all tests
npm run test:unit                            # Run unit tests only
npm run test:integration                     # Run integration tests only
npm run test:watch                           # Run tests in watch mode
npm run test:coverage                        # Generate test coverage report
npx prisma studio                            # Open Prisma DB GUI
npx prisma generate                          # Regenerate Prisma client
npx prisma migrate dev --name <name>         # Create + apply migration (dev)
npx prisma migrate deploy                    # Apply migrations (production)
```

---

## 22. Deployment Guide

### Option 1 — Local Kubernetes (Docker Desktop / minikube)

```bash
# Build image
docker build -t redsand-app:latest .

# Load into minikube (skip if using Docker Desktop k8s)
minikube image load redsand-app:latest

# Fill in secrets
# Edit k8s/base/secret.yaml — replace all <BASE64_...> values

# Deploy dev overlay
kubectl apply -k k8s/overlays/dev

# Watch pods
kubectl get pods -n redsand -w

# Port-forward and test
kubectl port-forward -n redsand svc/redsand-app 3000:80
curl http://localhost:3000/api/health
```

### Option 2 — Cloud Kubernetes (EKS / GKE / AKS)

```bash
# Build and push to registry
docker build -t ghcr.io/your-org/redsand-app:latest .
docker push ghcr.io/your-org/redsand-app:latest

# Update image in k8s/base/app-deployment.yaml to match registry

# Fill in secrets
# Edit k8s/base/secret.yaml

# Deploy prod overlay
kubectl apply -k k8s/overlays/prod

# Watch rollout
kubectl rollout status deployment/redsand-app -n redsand
```

### Option 3 — Docker on a VPS

```bash
# On your server
git clone https://github.com/Red-sand-Group/Redsand-backend.git
cd redsand-app

cp .env.example .env
nano .env   # fill in all production values

docker compose up -d --build
docker compose exec app npx prisma migrate deploy
docker compose ps
```

### Option 4 — Vercel (Next.js frontend only)

```bash
npm install -g vercel
vercel --prod
```

Set all environment variables in the Vercel dashboard under **Settings → Environment Variables**.

> Note: Vercel does not support persistent services. You will need managed cloud services (Supabase for Postgres, Upstash for Redis, MongoDB Atlas, Elastic Cloud).

### Option 5 — Manual VPS with PM2

```bash
npm run build

npm install -g pm2
pm2 start npm --name "redsand-api" -- start
pm2 save
pm2 startup
```

### Production Checklist

- [ ] All `.env` / Secret variables filled with real production values
- [ ] `npx prisma migrate deploy` run before first start
- [ ] Redis, PostgreSQL, MongoDB, Elasticsearch services running and reachable
- [ ] Razorpay and Stripe webhooks pointed to production URLs
- [ ] Firebase credentials configured for push notifications
- [ ] Internal cron endpoints secured with `INTERNAL_CRON_SECRET`
- [ ] CORS restricted to frontend domain
- [ ] Rate limiting enabled on all public endpoints
- [ ] SSL/TLS certificate configured (HTTPS)
- [ ] Docker restart policy set to `unless-stopped`
- [ ] Database ports NOT exposed publicly (internal network only)
- [ ] Backups configured for PostgreSQL and MongoDB volumes
- [ ] (Kubernetes) Secrets not committed in plaintext — use Sealed Secrets or Vault
- [ ] (Kubernetes) cert-manager installed for automatic TLS
- [ ] (Kubernetes) nginx-ingress-controller installed

---

## 23. Contributing Guidelines

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/your-feature`
3. Write code following the existing module structure
4. Add Zod validation schemas in `modules/<name>/schema.ts`
5. Document new endpoints in `src/lib/swagger.ts`
6. Add or update unit tests under `src/__tests__/unit/api/<module>/`
7. Add or update integration tests under `src/__tests__/integration/api/<module>/`
8. Run `npm run test:unit` and `npm run test:integration` — all must pass
9. Open a pull request with a clear description

### Code Conventions

- All services go in `src/modules/<name>/service.ts`
- All validation schemas go in `src/modules/<name>/schema.ts`
- All TypeScript types go in `src/modules/<name>/types.ts`
- Route handlers in `src/app/api/<path>/route.ts` should only call service functions — no business logic in routes
- Use `src/utils/response.ts` helpers for all API responses
- Always validate input with Zod before calling service functions

---

> Built by the Redsand Engineering Team
