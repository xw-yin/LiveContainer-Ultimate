#!/usr/bin/env bash
set -euo pipefail

# Clones exact LiveContainer/SideStore@6c257acf + submodules (SideSign@752d1ef6,
# minimuxer@f7799c48) and applies, in order:
#   1. xw-yin SideSign full stack (auth fixes + memory trio:
#      freeFeatures / injectedEntitlements / preserveAppEntitlements),
#      superseding the former keep-memory-entitlements patch.
#   2. minimuxer dual-stack loopback patch + xw-yin minimuxer 24-commit
#      CoreDevice transport/heartbeat stack (zero file overlap).
#   3. Ultimate refreshall deeplink + zh-Hans SwiftUI localization.
#   4. xw-yin SideStore optimizations as patches: console log (50028f00),
#      anisette offline catalog (ee0cdc00), minimuxer startup timeout
#      (3953f6b5, adapted), self-app resigned ID (4ef5e75d), foreground
#      reconnect (9a802621, adapted; must follow 3953f6b5), GetMoreRAM
#      (adapted; needs the SideSign stack from step 1).
#   5. Stage 3: BGProcessingTask automatic refresh (fec21241 + 14c17ab7
#      + b0ae6d43 settings UI + 296b8861 schedule/forwarding, adapted to
#      the community base: pairing preflight via PairingFileManager, and
#      a SideStoreRefreshService with only the automatic-refresh entry —
#      manual/shortcut refresh stays on Ultimate's performRefreshForReal
#      intent routing) + keychain login sharing for the LiveProcess
#      shortcut flow (6dd5d0a2 + 55ffb86d + f6969852 compile fixes).
#   6. Batch 1 (paid certificate): enterprise signing suite (355c4c27 +
#      93636828/adc693db/9e43f254 fix chain; 6d38344e is moot here, the
#      community base already loops per-profile), Pair This Device
#      (57e39e04/bfd5a197/a660193d/81010d42/02a91353), signing-mode banner,
#      certificate persistence (492931d5: drops synchronizable so the cert
#      item escapes the 4KB iCloud limit; stage 3's access-group sharing
#      stays), certificate-revoke crash fix (d21f4046), SignableCertificates
#      / ProfileManagement increments + 87d384d3 import-immediately.
#      Adapted to the community base: Settings advanced rows 12/13 replace
#      the dead Prompt AppExtns storyboard cell, PipelineHandler keeps the
#      base AppID checkbox alert (wildcard defaults appendTeamID off), and
#      unrelated fork changes (UI redesign, fingerprint fallbacks, refresh
#      history) are not carried over.
#   7. Batch 2 (pages): Refresh Attempts inset-grouped cards + clear-all /
#      swipe-delete / long-press copy (60c61909 + 6815e770, incl.
#      DatabaseManager.purgeRefreshAttempts and the storyboard style flip,
#      no oid changes), Liquid Glass AppID customization dialog
#      (d4182562 + 106807d4 keyboard avoidance; adapted so wildcard
#      enterprise still defaults appendTeamID off, unlike the fork's
#      hardcoded checked=true), composite pairing-file multi-select import
#      (5da40e1a; only the composite hunks, the fork's protocol-forcing
#      changes are not carried over), UserCustomizations increments
#      (light/dark colors + 50683553 ODA/adi.pb status), Pairing File
#      Management inset-grouped list (09779fb4; SettingsRowStyle already
#      arrived with batch 1). BonjourDiscovery V2 is NOT carried over: it
#      is unreachable dead code in the fork (entry and minimuxer/JIT/
#      wireless-pair consumers all use V1) and its resolveFirstService
#      lacks the domain/isPreferredCandidate parameters the minimuxer
#      stack's loopback-preferring discovery relies on.
#   8. Batch 3 (behavior fixes, final-tree semantics, adapted to the
#      community base): reconcile/cache-prune LiveContainer guards
#      (609317df; 16405ba7's aggressive uninstalled-app deletion never
#      existed in this base, so it is a no-op here), transport batch held
#      across the whole refresh pipeline incl. readiness + host app
#      refreshed last + cellular tunnel-stabilization gate + gray
#      unchecked-transport status dot (61a272d4/5a59a78e/4bbe98a9/
#      7caf077b/8437a8c2; BackgroundTasks import already arrived with
#      stage 3), dual-mode install fallback + real error descriptions
#      (3990d5fb), pairing protocol version isolation at storage/use AND
#      display layers (6b38153e — this supersedes batch 2's deliberate
#      both-protocols display; composite import still saves both subsets)
#      plus pairing detection/App Group mirror (5aef228c), GSA/anisette
#      chain (9fdac155/eea0107f/5aef228c: Windows anisette default,
#      blocked client-info/UA sanitization, SIM-resync ADI purge, ODA
#      remote fallback; ee0cdc00 offline catalog stays local-only),
#      manual-refresh history recorder + console log retention
#      (7557ef8d/9a36420d, feeding batch 2's Refresh Attempts page), and
#      shortcut background-auth presenter fallback (dc6903ed adapted to
#      SignInHandler/SignInFlowHandler — this base has no silentSignIn,
#      so the guard fails clearly at authenticationLoop; d32f443a's
#      noInstalledApps catch already exists in the intents).
#   9. Batch 4 (appearance + zh-Hans, final-tree semantics): adaptive
#      system colors throughout Settings and subviews (53cd997a/584492b5/
#      e52a37ce/ce84a2e7/ce4d0900 + later color commits; SettingsBackground
#      colorset becomes white/dark-gray, purple settings theme dropped),
#      Settings storyboard + view controller taken from the fork final
#      tree — Patreon/support, Change App Icon (display), and How it works
#      (instructions) sections removed, batch 1 tvOS row guards re-added;
#      the language entry lives on the host side (Ultimate 21-language
#      settings) and is untouched, ThemeManager/ThemePicker stay. Also
#      InsetGroup cell restyle, ConsoleLog adaptive theme, auth/licenses/
#      error-log appearance, tab titles localized, and the fork's
#      NSLocalizedString/LocalizedStringKey wrapping so the merged
#      zh-Hans Localizable table (SideStorePatches/zh-Hans) actually
#      reaches SwiftUI/UIKit strings. Stale storyboard oids from the
#      removed sections are dropped from every locale's Settings.strings.
#  10. Batch 5 (startup + source loading, final-tree semantics): cached
#      generation-marked minimuxer startup task shared by concurrent
#      callers, 30s wait bound clearing the cache on success/failure/
#      timeout, invalidateStalledStartup on recovery; post-start
#      fetchUDID(forceLive:) live check dropped, needsPairingPrompt now
#      driven by minimuxerStart success / invalidPairing failure
#      (isMinimuxerPairingFile helper in MinimuxerWrapper);
#      ensureMinimuxerStarted 3.5s bounded-probe short-circuit wired into
#      the boot sequence and PipelineRunner (cellular mode keeps its
#      data-toggle gate); 600ms refresh-all deeplink delay removed;
#      updateSourcesResult starts .success and updateAllSources only
#      shows loading when the library has no apps yet (bae5b123). Source
#      fetch timeout (AppConstants.Sources.fetchTimeout = 3.0 in
#      FetchSource/UpdateKnownSources) already exists in the community
#      base, and EMProxy start stays awaited inside the detached startup
#      task as in the fork's final form, so neither needs a hunk here.
#  11. Batch 6 (final-tree diff sweep): tree-level diff of the patched
#      base against xw-yin/SideStore develop 076a50a7, porting every
#      remaining fork-only change commit-level inventory missed —
#      default-source deletion, IPA multi-import queue, safe-area
#      layout group, source-refresh toast silence, batch-update
#      conflict guard, embedded-app cache recovery, fileURL fallback
#      chain, intent ensureMinimuxerStarted + continuation fix,
#      certificate host fallback, Stage bundle recovery, fingerprint
#      backfill, expiration-warning max-date, dumpProfiles empty-zip
#      detection, MinimuxerError.failureReason, Anisette/Connection/
#      WirelessPair/HealthCheck page fixes, ~20 files of localization
#      wrapping, and the fork's handwritten zh-Hans Localizable.strings
#      (2238 entries; storyboard strings stay with the host compile).
#      Deliberately not carried: host-identity blocks (Ultimate host
#      routing/swizzle contract), Bonjour V2 + LiveContainerSupport
#      dead code, ExperimentalFeatures duplicate Cellular Refresh row,
#      and base-newer equivalents (AppID appendTeamID default, status
#      dot, screenshot centering).
# The former tiered portal fallback patch is dropped: GetMoreRAM's
# free-team fallback in FetchProvisioningProfilesOperation supersedes it.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_DIR="${1:-SideStore-patched}"
SIDESTORE_COMMIT="6c257acf15ef95a47759aaf4ff73819d5305d03a"
EXPECTED_SIDESIGN_COMMIT="752d1ef602aa792a432ffa1e71646dc1ecf7363c"
EXPECTED_MINIMUXER_COMMIT="f7799c48a95a09ec4c94a8df58b0a55e0d8bb2bb"

rm -rf "$TARGET_DIR"
mkdir -p "$TARGET_DIR"

echo "==> Cloning LiveContainer/SideStore @ $SIDESTORE_COMMIT"
git -C "$TARGET_DIR" init -q
git -C "$TARGET_DIR" remote add origin https://github.com/LiveContainer/SideStore.git
git -C "$TARGET_DIR" fetch --depth=1 origin "$SIDESTORE_COMMIT"
git -C "$TARGET_DIR" checkout -q FETCH_HEAD

echo "==> Initializing submodules (shallow)"
git -C "$TARGET_DIR" submodule update --init --recursive --depth=1

apply_patch() {
  local dir="$1" patch="$2"
  echo "==> Applying $(basename "$patch")"
  git -C "$dir" apply --check "$SCRIPT_DIR/$patch"
  git -C "$dir" apply "$SCRIPT_DIR/$patch"
}

ACTUAL_SIDESIGN="$(git -C "$TARGET_DIR/Dependencies/SideSign" rev-parse HEAD)"
echo "==> SideSign HEAD: $ACTUAL_SIDESIGN"
if [ "$ACTUAL_SIDESIGN" != "$EXPECTED_SIDESIGN_COMMIT" ]; then
  echo "ERROR: Expected SideSign commit $EXPECTED_SIDESIGN_COMMIT, got $ACTUAL_SIDESIGN" >&2
  exit 1
fi
apply_patch "$TARGET_DIR/Dependencies/SideSign" sidesign-752d1ef6-to-030e7de-full.patch

ACTUAL_MINIMUXER="$(git -C "$TARGET_DIR/Dependencies/minimuxer" rev-parse HEAD)"
echo "==> minimuxer HEAD: $ACTUAL_MINIMUXER"
if [ "$ACTUAL_MINIMUXER" != "$EXPECTED_MINIMUXER_COMMIT" ]; then
  echo "ERROR: Expected minimuxer commit $EXPECTED_MINIMUXER_COMMIT, got $ACTUAL_MINIMUXER" >&2
  exit 1
fi
apply_patch "$TARGET_DIR/Dependencies/minimuxer" minimuxer-f7799c48-dualstack-loopback.patch
apply_patch "$TARGET_DIR/Dependencies/minimuxer" minimuxer-f7799c48-to-d8965473-full.patch

apply_patch "$TARGET_DIR" sidestore-044bd72a-refreshall-deeplink.patch
apply_patch "$TARGET_DIR" sidestore-044bd72a-zh-hans-swiftui.patch
apply_patch "$TARGET_DIR" sidestore-50028f00-console-log-shared.patch
apply_patch "$TARGET_DIR" sidestore-ee0cdc00-anisette-offline-catalog.patch
apply_patch "$TARGET_DIR" sidestore-3953f6b5-minimuxer-startup-timeout.patch
apply_patch "$TARGET_DIR" sidestore-4ef5e75d-self-app-resigned-id.patch
apply_patch "$TARGET_DIR" sidestore-9a802621-foreground-reconnect.patch
apply_patch "$TARGET_DIR" sidestore-6c257acf-getmoreram-adapted.patch
apply_patch "$TARGET_DIR" sidestore-stage3-automatic-refresh-keychain.patch
apply_patch "$TARGET_DIR" sidestore-batch1-paid-certificate.patch
apply_patch "$TARGET_DIR" sidestore-batch2-pages.patch
apply_patch "$TARGET_DIR" sidestore-batch3-behavior.patch
apply_patch "$TARGET_DIR" sidestore-batch4-appearance-i18n.patch
apply_patch "$TARGET_DIR" sidestore-batch5-startup-sources.patch
apply_patch "$TARGET_DIR" sidestore-batch6-tree-diff.patch

echo "==> Verifying applied diffs"
git -C "$TARGET_DIR/Dependencies/SideSign" diff --stat
git -C "$TARGET_DIR/Dependencies/minimuxer" diff --stat
git -C "$TARGET_DIR" diff --stat

echo "==> SideStore patched successfully at $TARGET_DIR"
