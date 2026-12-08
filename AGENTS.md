# Project Agent Rules

## Response Understanding & Accuracy Indicators

1. **Display Understanding & Accuracy Percentages**:
   - Every response must display both the agent's **understanding** of the user's request (starting from `0%`) and the **accuracy** of the response/implementation side by side at the very beginning of the reply (e.g., `이해도: 0% → 95% | 정확도: 95%`).
   - **Accuracy Criteria**:
     - **Below 90%**: Indicates there are still gaps, unverified parts, or items that need improvement/revision.
     - **90% or above**: Indicates the implementation/answer is solid and well-executed, though there may still be room to raise it further through additional verification.

2. **Clarify When Understanding Is Below 90%**:
   - If the evaluated understanding of the user's intent, requirements, or constraints is **below 90%**, do not proceed with assumptions or code edits.
   - Instead, ask targeted multiple-choice questions (using `ask_question`) so the user can select options to raise understanding to 90% or higher before proceeding.
