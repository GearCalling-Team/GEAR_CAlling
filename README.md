# GEAR_CAlling

> 30/12/2026 · [API đợt 1](handoff/I7A/SPRINT-01.md) · Đã giao 5 truy vấn đọc và kiểm thử resolver cục bộ bằng dữ liệu giả. [SQL LAB](handoff/DB-I5C.md) dùng để đối chiếu. Chưa nối Dev43.


**Hybrid PC Commerce · Smart PC Builder · Food & Party Rooms · Gaming Zone**

GEAR_CAlling is a hybrid web platform that connects technology shopping, custom PC building, group food ordering and casual gaming in one experience.

> **VI:** Nền tảng kết hợp mua sắm PC, smartphone và linh kiện, xây dựng cấu hình PC, đặt món ăn theo nhóm và khu trò chơi giải trí. Người dùng có thể mua hàng riêng hoặc tạo phòng cùng bạn bè để lên kế hoạch, quản lý ngân sách và chốt đơn chung.

## Product vision

Build a unified experience for customers who want to shop for technology, configure a compatible PC, organize a gaming night with friends and manage shared expenses without switching between separate applications.

The retail experience draws inspiration from Phong Vũ, GearVN, HACOM, Newegg and MemoryZone, while the PC configuration experience takes inspiration from PCPartPicker. GEAR_CAlling is an independent student project, not affiliated with these services.

## Core product modules

| ID | Module | Planned functionality | MVP priority |
| --- | --- | --- | --- |
| IAM | Identity & Access | Guest browsing, registration, login, account management and role-based access | P0 |
| CAT | PC & Smartphone Store | Product catalog, variants, search, filters, prices and specifications | P0 |
| PCB | Smart PC Builder | Select components, validate compatibility, estimate total cost and power, save builds and add a complete build to the cart | P0 |
| FOD | Food & Menu | Browse food and beverages, choose quantities and add selections to a personal cart or group room | P0 |
| ROM | Party Room | Create a room, invite friends, manage individual selections, lock the room and confirm a shared order | P0 |
| BUD | Smart Budget & Split Bill | Set a group budget, calculate individual shares, display remaining budget and warn about overspending | P0 |
| ORD | Hybrid Cart & Orders | Combine eligible technology and food items, review totals, confirm orders and track status | P0 |
| OPS | Store Operations & Inventory | Manage orders, products, menus, prices, stock and staff permissions; support warranty workflows where applicable | P0 |
| GAM | Gaming Zone & Leaderboard | Reaction Time and room leaderboards in milliseconds | P1 |
| DEL | Delivery & Fee Estimation | Delivery details and estimated delivery costs; fuel or distance-based estimates may be evaluated as an extension | P1 |
| SOC | Social & Sharing | Share and copy PC configurations; broader community features may follow | P1 / P2 |

P0 = essential MVP; P1 = planned enhancement; P2 = optional extension. Priorities follow the current requirements baseline and remain subject to team review.

## Signature hybrid experiences

### Smart PC Builder

- Select CPU, motherboard, RAM, GPU, storage, PSU, case and cooling.
- Check hardware compatibility and show errors, warnings or missing specification data.
- Calculate estimated build cost and power requirements.
- Save or share configurations and transfer selected components into the shopping cart.
- Product specification and retailer price comparisons are planned enhancements.

### Build Your Night

A connected shopping and entertainment experience:

1. A member creates a Party Room and invites friends.
2. Participants select eligible technology products or PC builds, food and drinks.
3. Smart Budget tracks group spending, while Split Bill calculates individual shares.
4. The host reviews and locks selections, then confirms a single shared order.
5. Store staff process the order. Members can track its status according to their access rights.

Split Bill is an expense calculation feature, not a promise of multi-party payment processing.

### Gaming Zone

The proposed web MVP includes one room game, [Reaction Time](docs/03-flows/BP-10.md). Each attempt starts with an independent random wait of 2–5 seconds. Players respond to a green CLICK NOW cue. Early input or loss of focus restarts only that attempt. The room leaderboard ranks completed games by the mean of five valid reactions in milliseconds, lowest first. Room chat and typing indicators are deferred beyond the MVP. Shopping and checkout work independently of gaming. Game and game-key sales are outside the MVP.

## User roles

| Role | Access |
| --- | --- |
| Guest | Browse and search products, menus, prices, specifications and publicly shared builds. Sign in to save builds, use the cart, place orders or join rooms. |
| Member | Manage personal builds, cart, orders and profile; create or join permitted rooms; use enabled gaming features. |
| Host | A member with additional permissions in their own room: manage participants and selections, set the room budget, lock and confirm the shared order. |
| Co-host | The Host may appoint or remove one Co-host while the room is open. The Host retains budget and checkout authority. |
| Staff | Process store orders and perform authorized inventory and operational tasks. |
| Admin | Inherits Member and Staff capabilities and manages system settings, catalog, prices, inventory and staff permissions. All actions remain subject to business rules and object-level authorization. |

## Scope and delivery

- Target: 12-week MVP for a two-person development team.
- Responsive web experience, with retail and dark gaming design directions and planned Vietnamese/English support.
- Payment flows are intended for simulation or sandbox testing during the MVP.
- Full-scale multiplayer games, real payment processing, live GPS tracking and standalone mobile applications are outside the initial MVP.
- Fuel-related delivery estimation is not a standalone fuel-tracking application in the current baseline.

## Project status

**Design review · 28 December 2026**

[Project handoff](handoff/PROJECT.md) · [Current checklist](handoff/CHECKLIST.md) · [Claude frontend tasks](handoff/CLAUDE-FE.md) · [API review](handoff/API-INTEGRATION.md)

[Dev43 backup and isolated restore](database/docs/reviews/17.12H_DEV43.md) passed on 28 December 2026. Local MySQL on port 3309 now serves 43 core tables in read-only mode. [API handoff](handoff/DB-3309.md) remains on hold. Web integration and end-to-end tests remain unverified.

## Legacy source strategy

Existing PC Picker and PC Store Management System projects will provide reusable business logic, database designs, UI components and test cases. Relevant game, food and delivery concepts from earlier projects may also be evaluated against the approved scope.

- Reuse, refactor or rewrite selected components after review.
- Keep the original repositories unchanged.
- Track source repository, branch, commit and file path for migrated code.
- Never import credentials, private keys, personal data or environment secrets.

## Development workflow

- `main` is the shared project baseline.
- Start task branches from an updated `develop` and open pull requests back to `develop`.
- Requirements, business rules, source mapping and test evidence will be maintained alongside development.
- No production application or deployment is included in this initial baseline.

Maintained by **GearCalling-Team**.
