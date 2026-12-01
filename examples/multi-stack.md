# External FastAPI, React/Vite and Electron project

A contributor verifies a fictional inventory application in an external repository. The API dependencies and imports confirm FastAPI. The desktop client has React and Vite dependencies, a Vite configuration and Electron main/preload code. Use both the [Python/FastAPI](../quality/profiles/python-fastapi.md) and [React/Vite](../quality/profiles/react-vite.md) profiles. Apply Electron controls within the second profile, which also covers TypeScript Vite clients. A distinct Next.js app would add the [TypeScript/Next.js profile](../quality/profiles/typescript-next.md).

**Request for Codex**

> Use `$quality-bootstrap` in LOCAL_COLLABORATOR mode. Verify the binding, keep quality infrastructure private and show Git status and the relevant diffs before and after. Reuse the repository tools and include the applicable Electron controls. Leave team CI and manifests untouched.

Store the local plan, baseline and exact mappings in the verified private workspace. Select API contract and integration evidence for the affected service, frontend behavior checks for the affected client and applicable Electron controls when privileged boundaries are touched. For example, a change to preload-to-main messaging calls for review of that message boundary. Determine risk from the actual change. Report a local simulation as local evidence and leave any remote CI status explicit. [Local Collaborator Mode](../docs/local-collaborator-mode.md)
