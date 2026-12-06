# GDPackage Export

The exporter behind [GDPackage](https://github.com/brohd11/godot-gdpackage), without its editor UI: export pipeline, release export, test CI, require tooling and min_version stamping.

Its release zip (`gdpackage-export-<version>.zip`) is the toolchain GDPackage's CI runs. It installs at `addons/_lib/gdpackage/export` and bundles its own libraries under `vendor/`, so it runs on its own in a CI workspace beside any package's pinned dependencies.

## Entry points

- `ci/release_cli.gd` and `ci/test_cli.gd` - headless release export and test CI:

  ```sh
  godot --headless --path <project> --script res://addons/_lib/gdpackage/export/ci/release_cli.gd -- <package dir> [--tree <checkout>] [--refresh] [--local]
  ```

- `ci/job.gd` - what a build workspace's autorun loads. Its path under the install path is the contract between a toolchain and the workspaces it builds.
- `GDPackageExportScript` - global base class for an export config's `pre_script` / `post_script`.

Everything else is reached through the `GDPackageExport` namespace. See GDPackage's docs for [releases](https://github.com/brohd11/godot-gdpackage/blob/main/export_ignore/doc/releases.md) and [testing](https://github.com/brohd11/godot-gdpackage/blob/main/export_ignore/doc/testing.md).
