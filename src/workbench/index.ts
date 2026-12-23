export {
  WorkbenchProvider,
  useWorkbenchStore,
  type WorkbenchStoreState,
  type WorkbenchSignInOptions,
  type WorkbenchStatus,
} from "./workbench-provider"
export {
  WORKBENCH_DEFAULT_HOST,
  WORKBENCH_API_PREFIX,
  WORKBENCH_SIGNED_OUT_SESSION,
  assertWorkbenchSignedIn,
  type WorkbenchProject,
  type WorkbenchSession,
  type WorkbenchSessionStatus,
  type WorkbenchUser,
} from "./types"
export {
  listWorkbenchSpace,
  getWorkbenchSpaceUsage,
  getWorkbenchSpaceDownloadUrl,
  createWorkbenchSpaceFolder,
  deleteWorkbenchSpaceFile,
  uploadWorkbenchSpaceFile,
  type SpaceFileDisposition,
} from "./space"
export {
  normalizeSpaceEntry,
  normalizeSpaceListing,
  normalizeSpaceUsage,
  normalizeSpacePresign,
  type WorkbenchSpaceEntry,
  type WorkbenchSpaceEntryType,
  type WorkbenchSpaceListing,
  type WorkbenchSpaceUsage,
  type WorkbenchSpacePresign,
} from "./space-types"
export {
  WorkbenchCloudProvider,
  selectWorkbenchCloudSelectedAssistant,
  selectWorkbenchCloudSelectedSession,
  useWorkbenchCloudStore,
} from "./workbench-cloud-context"
export {
  createWorkbenchAiSession,
  getWorkbenchAiSession,
  listWorkbenchAiSessions,
  listWorkbenchAssistants,
  sendWorkbenchAiMessage,
  type WorkbenchAiMessage,
  type WorkbenchAiSession,
  type WorkbenchAiSessionDetail,
  type WorkbenchAssistant,
} from "./ai"
// Not re-exported: `suite-host` pulls `lib/transport` → `lib/native-shell`,
// which uses React hooks. Through this barrel that would reach the root
// layout (a Server Component) and fail the build. Its one consumer imports
// the module directly.
export { listWorkbenchClientSuites, type WorkbenchClientSuite } from "./client"
export { useWorkbenchClientSuiteStore } from "./client-suite-store"
