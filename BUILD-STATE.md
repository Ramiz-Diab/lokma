# Lokma (لُقمة)

- Project type(s): App: cross-platform mobile (iOS + Android) + System: backend/API with AI + Web: admin panel
- Track: Startup (K → 0 → 9, no stages skipped)
- Stage: 0 Founder Office
- Next step: CEO decides go / pivot / stop on 00-validation.md; CEO runs the interviews (until 2026-12-14) and books a lawyer
- Last updated: 2026-11-30
- Model policy: auto routing (haiku / sonnet / opus) · Fable: off (default; the CEO can turn it on)
- Main-session model: the CEO picks it with /model. Recommended: opus for stages 0–2, sonnet from stage 3
- Spec mode: native
- Dual review: every PR
- Readiness: UNREVIEWED

## Gates
| # | Department | Status | Date | Artifact |
|---|---|---|---|---|
| K | Kickoff | approved | 2026-11-30 | docs/company/00-brief.md |
| 0 | Founder Office | report ready, awaiting the CEO's decision | 2026-11-30 | docs/company/00-validation.md |
| 1 | Product | pending | | docs/company/01-prd.md |
| 2 | Engineering Leadership | pending | | docs/company/02-architecture.md, 02-plan.md |
| 3 | Design | pending | | docs/company/03-design/ |
| 4 | Platform / DevOps | pending | | docs/company/04-platform.md |
| 5 | Engineering | pending | | backlog below |
| 6 | QA & Security | pending | | docs/company/06-launch-readiness.md |
| 7 | Release | pending | | docs/company/07-releases/ |
| 8 | Go-to-Market | pending | | docs/company/08-gtm.md |
| 9 | Operate & Grow | pending | | docs/company/09-reviews/ |

## Decisions
- 2026-11-30: Launch in Nazareth and the surrounding Arab towns; the business is registered in Israel (CEO).
- 2026-11-30: Commission on each order; the first 2 months are free for kitchens; the rate is set in stage 0.
- 2026-11-30: Payment by cash or Bit in the beta; in-app payment comes later through an Israeli provider (Grow, PayPlus or CardCom).
- 2026-11-30: Pickup, or the kitchen delivers. No couriers in the beta.
- 2026-11-30: Allergens: AI suggests them, the kitchen must confirm, and the customer sees a warning.
- 2026-11-30: Chat inside the app; phone numbers stay hidden.
- 2026-12-13: Sign-in is free: a 6-digit email code or Google, no SMS provider (CEO). Local test accounts keep fixed phone codes. Setup: docs/auth.md.
- 2026-11-30: Three languages (Arabic, Hebrew, English), with right-to-left and left-to-right layouts.
- 2026-11-30: Home-food licensing is researched in stage 0 with a lawyer. This blocks stage 7.
- 2026-11-30: Mobile framework: **Flutter** (CEO's choice; Flutter 3.47 is installed). It replaces the Expo assumption in the brief; confirm in stage 2.
- 2026-11-30: A throwaway Flutter prototype is built in `prototype/` for the interviews (CEO asked; spike exception to rule 3). The real app will not build on it.
- 2026-11-30: Stage 0 research: home food sales are formally unlicensed (business licence item 4.2ג) but tolerated in practice. Recommended 0% commission in the beta, then a flat kitchen fee (pending the CEO's decision).

## Backlog
### Now
- (filled in at stage 2: plan M1)

## Services
| Service | Status | Environments |
|---|---|---|
| (decided in stage 2 → 02-architecture.md) | | |

## Approvals log (level B)
| Date | Action | Scope | User's words |
|---|---|---|---|

## Model log
| Stage | Main work done by | Notes |
|---|---|---|
| K | main session | Kickoff interview in Arabic, 6 rounds |
| 0 | opus subagent (research) + main session | 00-validation.md, interview script, Flutter prototype |

## Risks and blockers
- Home-food licensing from the Ministry of Health is unknown (owner: CEO plus a lawyer; blocks stage 7).
- Getting the first 20 kitchens from zero (owner: CEO; personal outreach plus WhatsApp and Facebook groups).
- Scope pressure for a 3-month beta (owner: CTO in stage 2; a strict M1 cut).
- Collecting commission when payment is cash (owner: CEO; tested in stage 0). Recommendation: no % commission in the beta.
- Customers bypass the app through WhatsApp (owner: CEO; test with a concierge WhatsApp MVP).
- No interviews done yet; demand is unproven (owner: CEO; due 2026-12-14).
