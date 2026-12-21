# The archive project

Years of photos, phone backups and old files are spread across the desktop, the laptop and the Windows partitions on both. Most of it was dumped into folders and never looked at again. The goal is to get all of it onto one machine, throw away the duplicates, and end up with a library that can actually be browsed and backed up.

Nothing here is started yet. This file is the plan.

## Ground rules

Nothing gets deleted from a source until its copy has been verified by checksum. Copy first, sort later, delete last (if at all).

It all stays local. No cloud services and no uploads. Photo libraries hold personal things, so face recognition and search run on our own hardware or not at all.

Each stage is its own step that can stop halfway and pick up again later. This will take weeks of evenings, not one session.

## Where things are

| Source | What we know |
|---|---|
| Laptop, Linux home | Small. `~/Pictures` and `~/Documents` are nearly empty, `~/Downloads` is about 1 GB. |
| Laptop, Windows partition | `nvme0n1p3`, 262 GB NTFS. Contents unknown. |
| Desktop, Linux and Windows | Unknown. The desktop has been offline, so nothing has been measured yet. |
| iPhone backups | Somewhere on one of the Windows installs, probably under `Apple/MobileSync/Backup`. |
| Wired | 112 GB SSD with 94 GB free. Probably too small to hold everything. |

The destination is still open. The options are the desktop (if it has a big data drive), a large disk added to wired, or an external drive used as the collection point. Wired with a new disk is the most appealing: it's always on, and it could serve the photo library to every machine over Tailscale. Stage 1 decides this, because it says how much there is.

## Stage 1: inventory

A read-only script walks every source and writes a report: total size, counts by file type, the oldest and newest dates, and the biggest folders. NTFS partitions are mounted read-only for this, so Windows never has to boot. The script touches nothing; it only reads and lists.

The output is one report per source, kept next to this file in a folder that is not committed (the reports will contain file names). Reading them gives the real size of the job and settles where everything goes.

## Stage 2: collect

Everything is copied raw into one place, one folder per source:

```
archive/
  raw/
    laptop-windows/
    desktop-windows-d/
    desktop-home/
    iphone-backups/
```

`rsync` does the copying with checksums, and a manifest of hashes is written for every source. Folder structure is kept as it was. No renaming, no sorting, no judgement calls yet. Once a source's manifest matches its copy, that source is done and could in principle be wiped, but nothing gets wiped during this project unless it's decided explicitly later.

## Stage 3: duplicates

Exact duplicates are easy: same content hash, keep one. Years of dumping usually means the same photo exists in four places, so this alone should shrink things a lot.

Near-duplicates are harder. A photo that went through WhatsApp, a resized export and the original all look the same but hash differently. `czkawka` finds these by comparing what the images look like, and keeps the biggest, oldest original by default. Its suggestions get reviewed rather than applied blindly.

Duplicates are moved to a holding folder, not deleted, until the end.

## Stage 4: iPhone backups

An iTunes or Finder backup isn't a folder of photos. It's a database (`Manifest.db`) plus thousands of files with hashed names. `idevicebackup2 unback` from libimobiledevice, or a small script over `Manifest.db`, turns it back into the real file tree: camera roll, messages and attachments, notes.

Encrypted backups need the password they were made with. Unencrypted ones are readable as they are. Old backups from different years often overlap heavily, so these go through stage 3 again afterwards.

## Stage 5: organize and browse

Photos and videos get sorted into `YYYY/MM/` by the date they were taken, read from EXIF. Files with no EXIF date (screenshots, messenger images) fall back to the file date and go into a separate folder for a manual look. `exiftool` does the renaming and moving.

For browsing, the candidate is [Immich](https://immich.app): self-hosted, with a timeline, search and face grouping, all running locally. It would run on whichever machine ends up holding the library, with the library folder mounted read-only so Immich can never rearrange the originals. digiKam is the fallback if a server feels like too much.

This is also the stage where things get decided by hand: what to keep, what to archive somewhere out of the way, what to delete.

## Stage 6: back it up

Only once the library is sorted does a backup make sense, because then it's clear what's worth keeping. The plan is a nightly `restic` run from the library machine to a second machine, plus one copy off site (the Oracle VM, or a cheap storage bucket, encrypted by restic either way). This replaces the vaguer "we should have backups" item.

## Open questions

- How big is it all? Stage 1 answers this.
- Does the desktop have a large data drive, or does wired need a new disk?
- Are any of the iPhone backups encrypted, and are the passwords known?
- Immich or digiKam?
