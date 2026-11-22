# WasteWise development notes

Read PROJECT_CONTEXT.md and README.md before changing the app.
Build incrementally, keeping the user able to explain the code and workflow.
Use the existing Flutter/Dart structure, English UI and visual theme.
Keep practice-mode behaviour honest until Firebase and staff workflows exist.
Do not mark a preferred date as confirmed or simulate a real collector contact.
Keep app changes within the agreed proposal scope unless the user expands it.
For functional changes, run appropriate Flutter tests and static analysis.

Commit verified development steps with clear messages. The user wants ongoing GitHub commit history. Never commit credentials, local tool caches or build output.

Use short, simple English commit messages without long descriptions, as requested by the user.

The user expanded scope to free automatic area/date/collector assignment and foreground collector GPS/home maps. Confirm a preferred date only after a real trip and collector are saved atomically. Keep manual staff overrides. Do not enable billing or add paid AI/cloud functions; the user requested no payment. Call the rule-based feature automatic planning, not AI. Keep trip grouping simple and maintain the lecturer-requested sample data/testing plan.
