# LOW change · Correct an empty-state label

A catalog page contains a spelling error in an existing empty-state label. The wording fix leaves behavior, routing and permissions intact.

- **Acceptance.** Correct text appears in the existing empty state. Existing behavior remains intact.
- **Development.** Review the template diff and run the nearest existing rendering or text check if the repository has one.
- **Certification.** Use applicable FAST checks, including relevant formatting or lint. Inspect the rendered state if available. Reuse unrelated valid backend evidence.
- **Report.** Cite the checks actually run and their result. Mutation and full E2E are outside this change's scope unless inspection reveals a wider impact.

[LOW in the Risk Levels policy](../quality/policies/risk-levels.md#level-1--low)
