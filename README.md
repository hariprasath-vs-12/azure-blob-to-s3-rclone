# Azure Blob to AWS S3 Migration (rclone)

Small hands-on lab: copy files from **Azure Blob Storage** to **AWS S3** using **rclone**.

```
Azure Blob container  --(rclone, SAS token)-->  rclone machine  --(IAM access key)-->  AWS S3 bucket
```

> rclone copies data **through the machine it runs on**. Good for practice and small or medium data.
> For large production migrations, use AWS DataSync.

## Prerequisites

- Azure account and AWS account
- Linux, WSL, or macOS terminal
- rclone installed

```bash
curl https://rclone.org/install.sh | sudo bash
rclone version
```

## Repo layout

| File | Purpose |
|---|---|
| `rclone.conf.example` | Config template (copy and fill in) |
| `iam-policy.json` | Least-privilege S3 policy |
| `scripts/migrate.sh` | Test, copy, and verify |
| `.gitignore` | Keeps secrets out of Git |

## Steps

### 1. Azure setup (portal)

1. Create a **Storage account** (Standard, LRS).
2. Create a container, for example `source-data`. Access level: Private.
3. Upload a few small test files.
4. Container -> **Shared access tokens**:
   - Permissions: **Read + List** (both are required)
   - Expiry: short (for example, tomorrow)
   - Click **Generate SAS token and URL** and copy the **Blob SAS URL**.

### 2. AWS setup (console)

1. **S3** -> Create bucket (block public access ON).
2. **IAM** -> Policies -> Create policy -> JSON -> paste `iam-policy.json` (replace `<bucket-name>`).
3. **IAM** -> Users -> Create user (no console access) -> attach the policy.
4. User -> Security credentials -> **Create access key** (use case: CLI). Save both values.

### 3. Configure rclone

```bash
mkdir -p ~/.config/rclone
cp rclone.conf.example ~/.config/rclone/rclone.conf
nano ~/.config/rclone/rclone.conf     # fill in your values
chmod 600 ~/.config/rclone/rclone.conf
```

### 4. Run the migration

```bash
./scripts/migrate.sh <bucket-name>
```

Or manually:

```bash
rclone ls azure:                                   # list Azure files
rclone ls s3:<bucket-name>                         # S3 should be empty
rclone copy azure: s3:<bucket-name> --progress     # copy
rclone check azure: s3:<bucket-name>               # expect: 0 differences found
```

Files keep their container prefix, for example `source-data/file.pdf`.

### 5. Optional: incremental sync

Add a new file in Azure, then:

```bash
rclone sync azure: s3:<bucket-name> --dry-run   # preview first
rclone sync azure: s3:<bucket-name>
```

> Warning: `sync` deletes files in S3 that are not in Azure. Use `copy` if unsure.

## Troubleshooting

| Error | Cause | Fix |
|---|---|---|
| `403 AuthorizationPermissionMismatch` on `rclone ls azure:` | SAS has Read only | Regenerate SAS with **Read + List** (`sp=rl`) |
| `InvalidStorageClass` on copy | Azure access tier passed as S3 storage class | Add `storage_class = STANDARD` under `[s3]`, or use `--s3-storage-class STANDARD` |
| Browser shows `AuthenticationFailed` when opening the SAS URL | Browser treats it as a blob request | Ignore it. Test with `rclone ls azure:` instead |
| vi `E212: Can't open file for writing` | `~/.config/rclone` folder missing | `mkdir -p ~/.config/rclone` |
| Hash warnings on `rclone check` | Different hash types between Azure and S3 | Add `--size-only` |
| Azure archive-tier blobs fail | Archive blobs cannot be read directly | Rehydrate the blob first |

## Limits and costs

- rclone has no data cap. Speed depends on your internet.
- Azure charges **egress fees** for data leaving Azure. Use small files for practice.
- Data into S3 is free. S3 storage is billed.
- Azure blob metadata and tiers do not map 1:1 to S3.

## Security

- Never commit `rclone.conf`, SAS tokens, or access keys.
- Use a short-lived SAS with the minimum permissions.
- Use an IAM user limited to one bucket.
- Rotate or delete any key or token that was shown in a screenshot or log.

## Cleanup

```bash
# Local
rm ~/.config/rclone/rclone.conf
```

- **AWS**: empty and delete the S3 bucket. Delete the IAM access key, user, and policy.
- **Azure**: delete the resource group. Remove the SAS token.

## Next steps

- Repeat with **AWS DataSync** (production approach).
- Build the same setup with **Terraform**.
