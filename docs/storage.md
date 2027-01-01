# Storage and Backup Posture

## Storage model

The host uses mirrored hard disks with Linux software RAID 1 and ext4 filesystems. The data filesystem provides persistent storage for shared media and application data.

The repository intentionally omits physical disk serials, partition identifiers, exact array sizes, detailed media inventories, and host-specific utilization figures. Those operational details belong in private host documentation, not a public repository.

## Logical directory responsibilities

| Path | Intended contents |
|---|---|
| `/srv/shared/` | Media libraries and service-owned shared data |
| `/srv/appdata/` | Target location for application configuration and databases |
| `/srv/backups/` | Reserved for backup staging or destinations |

Existing application data is not automatically moved to these target paths. Any consolidation requires a separate migration with ownership checks, service shutdown requirements, verification, and rollback.

## RAID is not backup

RAID 1 mirrors writes across two disks. It can maintain availability after a single member-disk failure, but it also mirrors unwanted changes and deletions.

RAID does not protect against:

- Accidental deletion or overwrite
- Application bugs or filesystem corruption
- Malware or ransomware
- Host compromise
- Theft, fire, or other loss affecting the host
- Multiple disk failures or array-level failure

There is currently no independent local backup device. The media library therefore does not have a complete independent backup. This is an acknowledged risk, not a completed backup design.

## Database and configuration recovery

Database exports and copies of deployment configuration are useful recovery aids. They do not replace a backup of the files referenced by the database.

For Immich, the PostgreSQL database contains metadata and references to uploaded assets. A database dump without the corresponding upload files is not a complete backup. Conversely, a copy of upload files without the database does not preserve the full application state.

Until independent storage is available:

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

A future backup design should provide an independent copy of irreplaceable data, ideally with an offsite component and periodic restore testing. The current infrastructure does not yet meet that standard.

Any future backup destination must be evaluated for usable capacity, connectivity, failure independence, cost, retention, encryption, and restore time before being treated as protection.
