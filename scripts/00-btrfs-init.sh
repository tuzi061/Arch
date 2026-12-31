#!/bin/bash

# ==============================================================================
# 00-btrfs-init.sh - Pre-install Snapshot Safety Net (Root & Home)
# ==============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PARENT_DIR="$(dirname "$SCRIPT_DIR")"
source "$SCRIPT_DIR/00-utils.sh"

check_root

section "Phase 0" "System Snapshot Initialization"

# ------------------------------------------------------------------------------
# 0. Early Exit Check
# ------------------------------------------------------------------------------
log "Checking Root filesystem..."
ROOT_FSTYPE=$(findmnt -n -o FSTYPE /)

if [ "$ROOT_FSTYPE" != "btrfs" ]; then
    log "Root filesystem is not Btrfs ($ROOT_FSTYPE detected)."
    log "Skipping Btrfs snapshot initialization entirely."
    exit 0
fi

log "Root is Btrfs. Proceeding with pristine Snapshot Safety Net setup..."

# ------------------------------------------------------------------------------
# 1. Configure Root (/) & Home (/home)
# ------------------------------------------------------------------------------
# 【极致纯净】这里只装 snapper！不装任何多余工具
log "Installing Snapper..."
if ! exe pacman -S --noconfirm --needed snapper; then
    error "Failed to install snapper. Without it there is no snapshot to roll back to."
    exit 1
fi

# 用法: init_snapper_config <配置名> <挂载点>
init_snapper_config() {
    local name="$1"
    local target="$2"
    local snap_dir="${target%/}/.snapshots"
    local own_subvol=false created=false

    if snapper list-configs | grep -q "^$name "; then
        log "Config '$name' already exists."
        return 0
    fi

    # create-config 要自己创建 .snapshots 子卷，这个路径必须是空的。里面可能是用户已有的快照，
    # 所以只用 rmdir，有内容就停下来，不能 rm -rf。
    if mountpoint -q "$snap_dir"; then
        # 分区时已经为快照单独建了子卷（例如 @snapshots）并写在 fstab 里。先卸载，建好配置再挂回来。
        # 不挂回来的话，重启后 fstab 会把它盖在新建的子卷上面，这次建的快照就找不到了。
        own_subvol=true
        exe umount "$snap_dir" || return 1
    fi
    if [ -d "$snap_dir" ] && ! exe rmdir "$snap_dir"; then
        error "$snap_dir is not empty and no Snapper config uses it. Move it away, then run the installer again."
    elif exe snapper -c "$name" create-config "$target"; then
        created=true
    fi
    if [ "$created" = false ]; then
        # 把用户自己的快照子卷挂回去
        if [ "$own_subvol" = true ]; then exe mkdir -p "$snap_dir" && exe mount "$snap_dir"; fi
        return 1
    fi
    if [ "$own_subvol" = true ]; then
        exe btrfs subvolume delete "$snap_dir" && exe mkdir "$snap_dir" && exe mount "$snap_dir" \
        && exe chmod 750 "$snap_dir" || return 1
    fi
    success "Config '$name' created."

    exe systemctl enable snapper-cleanup.timer snapper-timeline.timer
    exe snapper -c "$name" set-config ALLOW_GROUPS="wheel" TIMELINE_CREATE="yes" TIMELINE_CLEANUP="yes" NUMBER_LIMIT="10" NUMBER_MIN_AGE="0" NUMBER_LIMIT_IMPORTANT="5" TIMELINE_LIMIT_HOURLY="3" TIMELINE_LIMIT_DAILY="0" TIMELINE_LIMIT_WEEKLY="0" TIMELINE_LIMIT_MONTHLY="0" TIMELINE_LIMIT_YEARLY="0"
}

log "Configuring Snapper for Root..."
if ! init_snapper_config root /; then
    error "Snapper could not be configured for /. Without it there is no snapshot to roll back to."
    exit 1
fi

if findmnt -n -o FSTYPE /home | grep -q "btrfs"; then
    log "Configuring Snapper for Home..."
    init_snapper_config home /home || warn "Snapper could not be configured for /home. A rollback will not restore /home."
fi

# ------------------------------------------------------------------------------
# 2. Create Initial Pristine Snapshot
# ------------------------------------------------------------------------------
section "Safety Net" "Creating Pristine Initial Snapshots"

if snapper list-configs | grep -q "root "; then
    if ! snapper -c root list --columns description | grep -q "Before Tuzi Setup"; then
        if exe snapper -c root create --description "Before Tuzi Setup"; then
            success "Pristine Root snapshot created."
        else
            error "Failed to create Root snapshot."; exit 1
        fi
    fi
fi

if snapper list-configs | grep -q "home "; then
    if ! snapper -c home list --columns description | grep -q "Before Tuzi Setup"; then
        if exe snapper -c home create --description "Before Tuzi Setup"; then
            success "Pristine Home snapshot created."
        else
            warn "Failed to create Home snapshot. A rollback will not restore /home."
        fi
    fi
fi

# ------------------------------------------------------------------------------
# 3. Deploy Rollback Scripts
# ------------------------------------------------------------------------------
# 同一个脚本装成两个命令，它按自己的文件名决定回到哪个快照
for name in tuzi-undochange tuzi-de-undochange; do
    exe install -Dm755 "$PARENT_DIR/undochange.sh" "/usr/local/bin/$name"
done

# 这两种布局 btrfs-assistant 不能恢复：/ 直接在顶层子卷上；/home/.snapshots 是单独挂载的子卷，它找不到对应关系
if mountpoint -q /home/.snapshots; then
    warn "/home/.snapshots is mounted separately. tuzi-undochange cannot roll back /home with this layout."
fi
if [ "$(findmnt -n -o FSROOT /)" = "/" ]; then
    warn "/ is the top-level Btrfs subvolume. tuzi-undochange cannot roll back this layout."
else
    log "Module 00 completed. Pure base system secured."
fi
