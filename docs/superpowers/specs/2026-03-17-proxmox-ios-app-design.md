# ProxmoxTool iOS/iPadOS App — Design Document

**Date:** 2026-03-17
**Status:** Implemented

---

## Problem

The mstdnca-proxmox-tool web app manages Proxmox VE infrastructure. PR #57 added 13 mobile-optimised REST endpoints (`/api/v1/...`). A native iOS/iPadOS app provides infrastructure operators fast, secure access to their environment from mobile devices.

---

## Goals

- Full feature parity with PR #57 API surface: auth, dashboard, guests, hosts, services, push notifications
- Keychain token storage with Face ID/Touch ID biometric gate on every foreground
- RBAC-aware UI (power controls hidden from Viewer role)
- NavigationSplitView (iPad: sidebar + detail; iPhone: stack)
- No third-party dependencies

---

## Architecture

**Pattern:** MVVM with ObservableObject + async/await

| Layer | Responsibility |
|-------|---------------|
| `APIClient` | URLSession wrapper, Bearer header injection, 401→refresh→retry |
| `Endpoints` | Enum of all 13 API paths + query params |
| `APIModels` | All Codable request/response structs |
| `KeychainManager` | SecItem wrapper for token storage |
| `BiometricManager` | LAContext wrapper for Face ID/Touch ID |
| `SessionManager` | Global ObservableObject — auth state machine, user profile |
| Domain ViewModels | Per-feature state (`DashboardViewModel`, `GuestsViewModel`, etc.) |
| Views | Thin — observe ViewModel, render state, call methods on interaction |
| `PushNotificationManager` | APNs registration, device token → `/api/v1/push/register` |
| `NotificationHandler` | UNUserNotificationCenterDelegate, deep-link parsing |

---

## Auth State Machine

```
        ┌──────────────┐
        │   loggedOut  │◄──── logout()
        └──────┬───────┘
               │ successful login
               ▼
        ┌──────────────┐   app foreground
        │    locked    │◄────────────────
        └──────┬───────┘
               │ biometric success
               ▼
        ┌──────────────┐
        │    active    │
        └──────────────┘
```

- Tokens persisted in Keychain
- State starts as `.locked` on launch if tokens exist
- Transitions to `.active` after successful biometric authentication
- Returns to `.locked` on every `scenePhase == .active` transition

---

## File Structure

```
ProxmoxTool.xcodeproj/
  project.pbxproj

ProxmoxTool/
  ProxmoxToolApp.swift         — @main, AppDelegate, push setup
  ProxmoxTool.entitlements     — aps-environment: development

  Networking/
    APIModels.swift            — All Codable types
    Endpoints.swift            — Enum of all 13 API paths
    APIClient.swift            — URLSession, token refresh, retry

  Auth/
    KeychainManager.swift      — SecItem CRUD
    BiometricManager.swift     — LAContext async wrapper
    AuthViewModel.swift        — Login action
    LoginView.swift            — Login form UI

  Session/
    SessionManager.swift       — Auth state, user profile, deep links

  Dashboard/
    DashboardViewModel.swift
    DashboardView.swift

  Guests/
    GuestsViewModel.swift      — List + power action
    GuestsListView.swift       — Searchable list with filter chips
    GuestDetailView.swift      — Detail + power action sheet

  Hosts/
    HostsViewModel.swift
    HostsListView.swift
    HostDetailView.swift       — Live metrics (CPU, memory, uptime)

  Services/
    ServicesViewModel.swift
    ServicesView.swift         — Grouped by guest, failed highlighted

  Notifications/
    PushNotificationManager.swift — APNs registration + backend webhook
    NotificationHandler.swift     — UNUserNotificationCenterDelegate

  Views/
    ContentView.swift          — Root router (loggedOut/locked/active)
    MainAppView.swift          — NavigationSplitView
    BiometricLockView.swift    — Unlock screen
    Components/
      StatCard.swift
      StatusBadge.swift        — PowerStateBadge, ServiceStatusBadge, GuestTypeBadge
      PowerActionSheet.swift   — Contextual power action menu

  Assets.xcassets/
```

---

## API Endpoints Consumed

| Endpoint | Method | Used by |
|----------|--------|---------|
| `/api/v1/auth/login` | POST | AuthViewModel |
| `/api/v1/auth/refresh` | POST | APIClient (auto) |
| `/api/v1/auth/logout` | POST | SessionManager |
| `/api/v1/me` | GET | AuthViewModel post-login |
| `/api/v1/dashboard/summary` | GET | DashboardViewModel |
| `/api/v1/dashboard/alerts` | GET | DashboardViewModel |
| `/api/v1/guests` | GET | GuestsViewModel |
| `/api/v1/guests/<id>` | GET | GuestDetailViewModel |
| `/api/v1/guests/<id>/power` | POST | GuestDetailViewModel, GuestsViewModel |
| `/api/v1/hosts` | GET | HostsViewModel |
| `/api/v1/hosts/<id>` | GET | HostDetailViewModel |
| `/api/v1/services` | GET | ServicesViewModel |
| `/api/v1/push/register` | POST | PushNotificationManager |
| `/api/v1/push/<id>` | DELETE | PushNotificationManager |

---

## Key Decisions

| Decision | Choice | Reason |
|----------|--------|--------|
| Auth storage | Keychain + biometric gate | Secure, standard iOS pattern |
| Token refresh | Auto-retry on 401 | Transparent to all ViewModels |
| Navigation | NavigationSplitView | iPad-native, collapses on iPhone |
| Push | APNs via backend relay | Matches PR #57 push webhook model |
| RBAC | Hide actions in UI | Better UX than showing and rejecting |
| Dependencies | None | Pure SwiftUI + Foundation |

---

## Verification Checklist

- [ ] Build succeeds: open `ProxmoxTool.xcodeproj` in Xcode 15+, build for iOS 17 simulator
- [ ] Login: enter server URL + credentials → tokens in Keychain
- [ ] Biometric gate: kill & relaunch → Face ID prompt
- [ ] Dashboard: stats grid renders, pull-to-refresh works
- [ ] Guests: search, filter chips, navigation to detail
- [ ] Guest detail: power action sheet visible for Operator+ role only
- [ ] Hosts: list loads, detail shows live metrics; hidden for Viewer role
- [ ] Services: grouped by guest, failed services highlighted red
- [ ] Push (real device): permission granted → device token registered at `/api/v1/push/register`
- [ ] Token refresh: expire access token manually → transparent refresh, no re-login
- [ ] iPad: NavigationSplitView sidebar renders correctly
