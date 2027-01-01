# Storage and Backup Posture

## Storage model

The host uses mirrored hard disks with Linux software RAID 1 and ext4 filesystems. The data filesystem provides persistent storage for shared media and application data.

The repository intentionally omits physical disk serials, partition identifiers, exact array sizes, detailed media inventories, and host-specific utilization figures. Those operational details belong in private host documentation, not a public repository.

## Logical directory responsibilities

| Path | Contents |
|---|---|
| `/srv/shared/` | Media libraries and service-owned shared data |
| `/srv/appdata/` | Persistent application configuration for services assigned to appdata |
| `/srv/backups/` | Backup staging and local backup data |

Foundry is an exception to the appdata convention. Its configuration, application data, logs, and application backups remain under `/srv/shared/foundry/`. Its container cache remains in an existing Docker-managed volume.

## RAID is not backup

RAID 1 mirrors writes across two disks. It can maintain availability after a single member-disk failure, but it also mirrors unwanted changes and deletions.

RAID does not protect against:

- Accidental deletion or overwrite
- Application bugs or filesystem corruption
- Malware or ransomware
- Host compromise
- Theft, fire, or other loss affecting the host
- Multiple disk failures or array-level failure

An independent backup destination and tested restore procedure have not yet been established for the full data set. A backup directory on the same RAID array is not an independent copy. This is an acknowledged risk, not a completed backup design.

## Database and configuration recovery

Database exports and copies of deployment configuration are useful recovery aids. They do not replace a backup of the files referenced by the database.

For Immich, the PostgreSQL database contains metadata and references to uploaded assets. A database dump without the corresponding upload files is not a complete backup. Conversely, a copy of upload files without the database does not preserve the full application state.

Until independent storage is configured and verified:

- Retain original photos and videos on their source devices where practical.
- Configure client uploads as one-way backup operations, not deletion synchronization.
- Keep host-local credentials out of Git.
- Document database-export procedures and test that exports can be read.
- Do not describe database exports as a complete Immich backup.
- Make the lack of an independent media copy visible in risk documentation.

## Immich storage considerations

Immich is planned to use managed uploads for new photo and video backups. Its upload directory and PostgreSQL database must reside on local host storage, not a network share.

The host currently uses HDD-backed storage. The Immich deployment must account for this using the application's supported HDD database-storage setting and realistic expectations for database and thumbnail performance.

The available filesystem capacity must be checked again immediately before deployment. Existing free-space measurements are snapshots, not reservations for Immich.

## Future backup design

Before deploying Immich, establish an independent backup target with enough usable capacity for the selected data set. Evaluate connectivity, failure independence, cost, retention, encryption, recovery time, and restore testing.

A future design should provide an independent copy of irreplaceable data, ideally with an offsite component. Do not treat a purchased but unconfigured drive, RAID mirror, or database export as a completed backup solution.
