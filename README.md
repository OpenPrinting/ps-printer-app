# PostScript Printer Application

## INTRODUCTION

This repository contains a Printer Application for PostScript printers
that uses [PAPPL](https://www.msweet.org/pappl) to support IPP
printing from multiple operating systems. In addition, it uses the
resources of [cups-filters
2.x](https://github.com/OpenPrinting/cups-filters) (filter functions
in libcupsfilters, libppd) and
[pappl-retrofit](https://github.com/OpenPrinting/pappl-retrofit)
(encapsulating classic CUPS drivers in Printer Applications). This
work (or now the code of pappl-retrofit) is derived from the
[hp-printer-app](https://github.com/michaelrsweet/hp-printer-app).

Your contributions are welcome. Please post [issues and pull
requests](https://github.com/OpenPrinting/ps-printer-app).


### This Printer Application is a working model for

- A non-raster Printer Application: Destination format is PostScript,
  a high-level/vector format. Input data in PostScript or PDF is
  accepted and needed conversion is done without any inbetween raster
  steps.

- A Printer Application which uses the new filter functions of
  cups-filters 2.x. Filter functions are library functions derived
  from the CUPS filters and contain decades of development and
  refinement starting from the introduction of CUPS in 2000.

- A retro-fit Printer Application for classic CUPS drivers, in this
  case the simplest form of only PPD files for PostScript printers. It
  lists PPD files from repositories included in the Snap, loads the
  PPD needed for the actual printer, extracts options from the PPD to
  display them in the web interface, accepts job settings as IPP
  attributes, and inserts the PostScript code provided by the PPD
  correctly into the output data stream.

- A Printer Application which does not pass through raw (input format
  is printer's native format) jobs. To assure that always the
  PostScript code of the PPD file is inserted into the output stream,
  we call the printer's native format
  "application/vnd.printer-specific" which does not exist as input
  format, so "application/postscript" input is forced through the
  pstops() filter function.

- An expandable Printer Application: The user can add PPD files via the
  administration web interface to support additional printer models.

Further properties are:

- To avoid the need to re-invent the code for forking into sub-processes
  so that we can pass data through a sequence of filters, we create a
  filter function to send the data off to the printer and form a chain
  of the actually converting filter function (one of pstops() and
  pdftops()) with this filter function using the filterChain() filter
  function.

- For PWG/Apple Raster input we use raster callbacks so that the
  processing is streaming, allowing for large and even infinitely long
  jobs. We use libppd functions to insert the PPD option's PostScript
  code in the output stream and the filterPOpen() function to create a
  file descriptor for the libppd functions to send data off to the
  device.

- The PostScript Printer Application Snap has all PostScript PPD files
  of the [foomatic-db](https://github.com/OpenPrinting/foomatic-db)
  and [HPLIP](https://developers.hp.com/hp-linux-imaging-and-printing)
  projects built-in, so most PostScript printer PPDs which usually
  come with Linux Distributions. To avoid that this vast number of
  PPDs blows up the size of the Snap, we highly compress them using
  [pyppd](https://github.com/OpenPrinting/pyppd). Note that some PPDs
  use certain CUPS filters for extra functionality. These filters are
  included in the Snap, so the extra functionality is supported (in
  most cases PIN-protected printing). The user can add additional PPDs
  without needing to rebuild the Snap (see below).

- We use the printer's IEEE-1284 device ID to identify at first that
  it is a PostScript printer (via CMD: field) to see whether it is
  supported at all and only then check via make and model whether we
  explicitly support it with a PPD. PostScript printers for which
  there is no PPD get a generic PPD assigned. By the check of the CMD:
  field before make/model lookup we assure that if PostScript is
  provided by an add-on module that the module is actually installed.

- Standard job IPP attributes are mapped to the PPD option settings
  best fitting to them so that users can print from any type of client
  (like for example a phone or IoT device) which only supports
  standard IPP attributes and cannot retrive the PPD options. Trays,
  media sizes, media types, and duplex can get mapped easily, but when
  it comes to color and quality it gets more complex, as relevant
  options differ a lot in the PPD files. Here we use an algorithm
  which automatically (who wants hand-edit ~10000 PPDs for the
  assignments) finds the right set of option settings for each
  combination of `print-color-mode` (`color`/`monochrome`),
  `print-quality` (`draft`/`normal`/`high`), and
  `print-content-optimize`
  (`auto`/`photo`/`graphics`/`text`/`text-and-graphics`) in the PPD of
  the current printer. So you have easy access to the full quality or
  speed of your printer without needing to deal with printer-specific
  option settings (the original options are still accessible via web
  admin interface).

- The printer capabilities for a given printer model (a "driver" in
  the Printer Application) are not static throughout the life of the
  print queue set up in the Printer Application. The user can
  configure via a page in the web admin interface which hardware
  accessories (extra paper trays, duplex unit, finishers, ...) are
  installed on the printer and the Printer Application updates the
  driver data structure and with this the printer capabilities. The
  response to a get-printer-attributes IPP request gets updated
  appropriately.

- PostScript is a full-fledged programming language and many PostScript
  printers allow querying settings of options and the presence of
  installable hardware accessories executing appropriate PostScript
  code. If a setting can get queried, the manufacturer puts the needed
  PostScript code into the PPD file, together with the queriable option.
  These queries are supported by the web interface of the Printer
  Application.

- Available printer devices are discovered (and used) with CUPS'
  backends and not with PAPPL's own backends. This way quirk
  workarounds for USB printers with compatibility problems are used
  (and are editable) and PostScript output can get sent to the printer
  via IPP, IPPS (encrypted!), and LPD in addition to socket (usually
  port 9100). The SNMP backend can get configured (community, address
  scope).

- If you have an unusual system configuration or a personal firewall
  your printer will perhaps not get discovered. In this situation the
  fully manual "Network Printer" entry in combination with the
  hostname/IP field can be helpful.


### Remark

- This Printer Application and its snapping is derived from the
  hp-printer-app, which uses the "avahi-observe" Snap interface to
  access DNS-SD. This does not work for registering printers. In this
  Printer Application this is already corrected to "avahi-control".


### To Do

- On the "Add PPD files" page in the list of already added user PPD
  files mark which ones are actually used by a printer which got set
  up in the Printer Application, to avoid that the user removes these
  files.

- Human-readable strings for vendor options (Needs support by PAPPL:
  [Issue #58: Localization
  support](https://github.com/michaelrsweet/pappl/issues/58))

- Internationalization/Localization (Needs support by PAPPL: [Issue
  #58: Localization
  support](https://github.com/michaelrsweet/pappl/issues/58))

- SNMP Ink level check via ps_status() function (Needs support by PAPPL:
  [Issue #83: CUPS does IPP and SNMP ink level polls via backends,
  PAPPL should have functions for
  this](https://github.com/michaelrsweet/pappl/issues/83))

- Build options for cups-filters, to build without libqpdf and/or
  without libppd, the former will allow to create the Snap of this
  Printer Application without downloading and building QPDF


## THE SNAP

### Installing and building

To just run and use this Printer Application, simply install it from
the Snap Store:

```
sudo snap install --edge ps-printer-app
```

Then follow the instructions below for setting it up.

To build the Snap by yourself, in the main directory of this
repository run

```
snapcraft snap
```

This will download all needed packages and build the PostScript
Printer Application. Note that PAPPL (upcoming 1.0) and cups-filters
(upcoming 2.0) are pulled directly from their GIT repositories, as
there are no appropriate releases yet. This can also lead to the fact
that this Printer Application will suddenly not build any more.

NOTE: There is a bug in Ubuntu Groovy (20.10) that prevents it from
building Snaps, see [this discussion on the Snapcraft
forum](https://forum.snapcraft.io/t/build-fails-with-a-mksquashfs-error-cannot-pack-root-prime/). The
problem is already solved but did not make it into Groovy yet.

Any older (like 20.04) or newer (like 21.04) Ubuntu version should work.

To install the resulting Snap run

```
sudo snap install --dangerous ps-printer-app_1.0_amd64.snap
```


### Setting up

The Printer Application will automatically be started as a server daemon.

Enter the web interface

```
http://localhost:8000/
```

Use the web interface to add a printer. Supply a name, select the
discovered printer, then select make and model. Also set the installed
accessories, loaded media and the option defaults. Accessory
configuration and option defaults can also offen get polled from the
printer.

Then print PDF, PostScript, JPEG, Apple Raster, or PWG Raster files
with

```
ps-printer-app FILE
```

or print with CUPS, CUPS (and also cups-browsed) discover and treat
the printers set up with this Printer Application as driverless IPP
printers (IPP Everywhere and AirPrint).

You can also add PPD files without rebuilding the Snap, either by
using the "Add PPD files" button in the web interface or by manually
copying PPD files:

```
sudo cp PPDFILE /var/snap/ps-printer-app/common/ppd/
```

After manually copying (or removing) PPD files you need to restart the
server or in the web interface, on the "Add PPD files" page click the
"Refresh" button at the bottom. This adds the changes to the internal
driver list.

On the "Add Printer" page in the drop-down to select the driver,
user-added PPD files are marked "USER-ADDED". When setting up a
printer with automatic driver selection, user-added PPD files are
preferred.

`PPDFILE` in the command line above cannot only be a single PPD file
but any number of single PPD files, `.tar.gz` files containing PPDs
(in arbitrary directory structure) and PPD-gemerating executables
which are usually put into `/usr/lib/cups/driver`. You can also create
arbitrary sub-directory structures in
`/var/snap/ps-printer-app/current/ppd/` containing the mentioned types
of files. Only make sure to not put any executables there which do
anything else than listing and generating PPD files.

Note that with the web interface you can only manage individual PPDs
(uncompressed or compressed with `gzip`) in the
`/var/snap/ps-printer-app/current/ppd/` itself. Archives, executables,
or sub-directories are not shown and appropriate uploads not
accepted. This especially prevents adding executables without root
rights.

Any added PPD file must be for PostScript printers, as non-PostScript
PPD files are for CUPS drivers and so they would need additional files
in order to work and such files are not supported by this Printer
Application. The "Add PPD files" page shows warnings if such files get
uploaded.

For security, the `foomatic-rip` filter only runs the command lines
and option settings of PPD files whose hashes it knows. The hashes
for the PPD files included in the Snap are built in. If you add a PPD
file which uses `foomatic-rip` (it has `*FoomaticRIPCommandLine`
lines), jobs fail with "The value of the key FoomaticRIPCommandLine is
not among the allowed values" until you add its hashes. Run this
after adding the PPD file (it is in
`/var/snap/ps-printer-app/common/ppd/` then):

```
sudo mkdir -p /var/snap/ps-printer-app/common/foomatic/hashes.d
sudo ps-printer-app.foomatic-hash --ppd /var/snap/ps-printer-app/common/ppd/PPDFILE /var/snap/ps-printer-app/common/foomatic-values.txt /var/snap/ps-printer-app/common/foomatic/hashes.d/user.hashes
```

The hashes are used from the next job on, no restart is needed. Check
the values listed in `/var/snap/ps-printer-app/common/foomatic-values.txt`
before you trust a PPD file from an unknown source: they are the
commands which `foomatic-rip` will run.

See

```
ps-printer-app --help
```

for more options.

Use the "-o log-level=debug" argument for verbose logging in your
terminal window.

To trace the commands run by the Snap's start-up scripts (shell
`set -x`, shown in `journalctl`), set the `debug` option and restart
the Snap:

```
sudo snap set ps-printer-app debug=true
sudo snap restart ps-printer-app
```

Set it back with `sudo snap set ps-printer-app debug=false` (or `sudo
snap unset ps-printer-app debug`).

You can add files to `/var/snap/ps-printer-app/common/usb/` for
additional USB quirk rules. Edit the existing files only for quick
tests, as they get replaced at every update of the Snap (to introduce
new rules).

You can edit the `/var/snap/ps-printer-app/common/cups/snmp.conf` file
for configuring SNMP network printer discovery.

The "Network Printer" entry on the "Add Printer" page only takes a
host name or IP address and sends the jobs to port 9100 (socket). For
a printer or print server which only accepts LPD/LPR jobs, and so also
needs a queue name, add the printer on the command line with a
`cups:lpd://` device URI:

```
ps-printer-app add -d PRINTERNAME -v cups:lpd://HOST/QUEUE -m DRIVER
```

`ps-printer-app drivers` lists the values for `DRIVER`. After that the
printer appears in the web interface and you can configure it there as
usual.

Some manufacturer PPD files call an extra filter in a `*cupsFilter`
line, for example to add user authentication or account tracking:

```
*cupsFilter: "application/vnd.cups-postscript 0 KMbeuEmpPS.pl"
```

The Snap's own filter directory is read-only, so install such a
filter in `/var/snap/ps-printer-app/common/filter/`, owned by root and
not writable by group or others:

```
sudo mkdir -p /var/snap/ps-printer-app/common/filter
sudo install -o root -g root -m 0755 KMbeuEmpPS.pl /var/snap/ps-printer-app/common/filter/
```

Then change the `*cupsFilter` line of the PPD file to the absolute
path of the filter before you add the PPD:

```
*cupsFilter: "application/vnd.cups-postscript 0 /var/snap/ps-printer-app/common/filter/KMbeuEmpPS.pl"
```

The filter runs inside the Snap, so it can only use programs which
the Snap and its base snap contain, not programs installed on the
host system. Shell scripts work. Perl scripts work only on Snap
builds whose base snap contains Perl (core22 does, core26 does not).

Without the filter the PPD file still works: jobs print with the
options of the PPD file, but without the extra features of the filter.
The "Add PPD files" page shows the results of a PPD file check, for
example "Missing cupsFilter file", missing translation strings, or
"wrong capitalization" for a filter with an absolute path. The PPD
file is still added if it can be loaded; it then appears in the driver
list marked "USER-ADDED".

## CLOUD-NATIVE OCI CONTAINER & SYSTEMD QUADLET

Build from the root of this checkout on Linux. Choose **one** of the
three methods below. They use the host network and TCP port 8000.
Run the commands as a regular user on a trusted network.

All three examples mount the host's system bus socket. Check that
`test -S /run/dbus/system_bus_socket` succeeds before starting.
For network discovery, the host also needs a running Avahi daemon
and multicast DNS on the LAN. The application runs with your UID
and GID and uses the image's `lp` group for access to printer files
and backends.

If the host runs a firewall, allow incoming multicast DNS (UDP 5353)
and TCP port 8000. With firewalld (Fedora, RHEL, CentOS Stream,
Rocky Linux, AlmaLinux, openSUSE):

```sh
sudo firewall-cmd --permanent --add-service=mdns &&
sudo firewall-cmd --permanent --add-port=8000/tcp &&
sudo firewall-cmd --reload
```

If your interface is not in the default zone, add `--zone=<zone>` to
the first two commands. Without these rules the web interface works on
the host itself, but other machines cannot print to the queue and stop
finding it after a few minutes. On RHEL-compatible hosts, install Avahi with
`sudo dnf install avahi` and start it with
`sudo systemctl enable --now avahi-daemon`.

**Host security policy.** The application registers its queues with
the host's Avahi daemon over the system bus. Host policy can block
discovery even when the web interface and direct IPP printing work.

- **SELinux:** The default container type can be denied write access
  to the system bus socket. For discovery on an enforcing host, use
  the [app-specific SELinux policy](#selinux-discovery) before starting.
- **AppArmor with D-Bus mediation:** Docker's default profile can deny
  the bus call that starts DNS-SD. On Ubuntu and Linux Mint this was
  reproduced with Docker. See the [Docker deployment instructions](#rootful-docker-on-linux)
  for the app-specific profile.

### SELinux discovery

The examples keep the container runtime's default SELinux confinement.
On an enforcing host, install the app policy before enabling the
`ps_printer_app_t` type for DNS-SD. Direct IPP can work with the default
type even when it cannot advertise the queue.

With `container-selinux` installed on the host, load the policy from
this checkout:

```sh
sudo semodule -i packaging/selinux/ps_printer_app.cil
```

The module uses a dedicated container type and adds the system D-Bus
and Avahi permissions it needs. It also includes permissions for
mapped USB printer devices. The default `container_t` rules are unchanged.

- **Quadlet:** In the installed or trial copy, uncomment
  `SecurityLabelType=ps_printer_app_t` before reloading and starting the
  unit. If an older unit has `SecurityLabelDisable=true`, remove that
  setting when switching it to the dedicated type.
- **Direct Podman:** Add `--security-opt label=type:ps_printer_app_t`
  to the launch example before the image name.
- **Docker Engine on Linux:** The daemon must have
  [SELinux support enabled](https://docs.docker.com/reference/cli/dockerd/).
  Check `docker info --format '{{json .SecurityOptions}}'` for
  `name=selinux` before using the same label option. Verify the running
  container's label with `docker inspect -f '{{.ProcessLabel}}' ps-printer-app`.

After starting with Podman or Quadlet, check the running container's
type and host enforcement:

```sh
/usr/sbin/getenforce
podman container inspect -f '{{.ProcessLabel}}' ps-printer-app
```

Expect `Enforcing` and a process label with type `ps_printer_app_t`. Use
the trial container name when checking an upgrade. The dedicated type
was verified on Fedora Cloud 45 and openSUSE Tumbleweed with Quadlet,
direct Podman and Docker, and on Fedora Silverblue 45 with Quadlet and
direct Podman. The checks covered discovery and printing after restart
and the copy-first upgrade and rollback. An earlier test used an
emulated USB printer with rootless Quadlet on Fedora Cloud 45.

To remove the module, stop all containers using the type. Comment out
the type in each Quadlet and remove the label option from direct-run
commands. For Quadlet, run `systemctl --user daemon-reload`. Then remove
the module:

```sh
sudo semodule -r ps_printer_app
```

Start the Quadlet again, or recreate the direct-run container with its
existing app volumes and the updated command. The container will use
the runtime's default label. Queue discovery may be unavailable until
the app policy is restored.

**First installation only.** The standard launch examples below use the
default container and volume names. For an existing installation, use
the upgrade procedure with distinct names to preserve a rollback path.

### Copy-first upgrades with rootless Podman

Run these commands on the Linux Podman host, as the user who owns the
existing deployment. They assume two dedicated local named volumes
and GNU tar. Use the same user and UID/GID mappings when restoring.
If you use bind mounts, a volume driver, or shared data, use your
storage system's snapshot and recovery procedure instead.

Build or load the new image under a separate local tag before stopping
the old service. Record the existing queue names, UUIDs and settings.
Drain print jobs and pause new submissions during the trial. Keep the
previous image, launch configuration and both original volumes until
you've accepted the upgrade. If the old deployment uses Quadlet, note
the old service name and save a copy of its source unit and any
drop-ins.

#### Create the backup and trial volumes

Start a separate shell by typing `sh` and pressing Enter. Run each
block separately in that shell so the variables and functions persist.
The commands use `set -eu` and `exit`. If the shell exits early, check
the service and trial state before continuing. Use the names in
`deployment.txt` for [rollback](#roll-back-an-upgrade).

Set the old container name, old systemd service
name if applicable, and new local image tag. The commands inspect the
running deployment to find the actual volume names before stopping it.
The data volume contains settings and uploaded PPDs. The spool volume
holds submitted jobs.

```sh
set -eu
old_container=ps-printer-app
old_service=                      # Example: ps-printer-app.service
new_image=localhost/ps-printer-app:local

data_path=/var/lib/ps-printer-app
spool_path=/var/spool/ps-printer-app
old_image=$(podman container inspect --format '{{.Image}}' "$old_container")
new_id=$(podman image inspect --format '{{.Id}}' "$new_image")
mounted_volume() {
    mounts=$(podman container inspect --format '{{range .Mounts}}{{if eq .Type "volume"}}{{println .Destination .Name}}{{end}}{{end}}' "$old_container") || return 1
    printf '%s\n' "$mounts" | awk -v path="$1" '$1 == path { print $2 }'
}
old_data=$(mounted_volume "$data_path")
old_spool=$(mounted_volume "$spool_path")
if [ -z "$old_data" ] || [ -z "$old_spool" ] || [ "$old_data" = "$old_spool" ]; then
    printf 'Expected separate named data and spool volumes.\n' >&2
    exit 1
fi
for volume in "$old_data" "$old_spool"; do
    config=$(podman volume inspect --format '{{.Driver}} {{len .Options}}' "$volume")
    if [ "$config" != 'local 0' ]; then
        printf 'Expected a plain local volume: %s\n' "$volume" >&2
        exit 1
    fi
done

backup_dir=$(mktemp -d "$HOME/ps-printer-app-upgrade.XXXXXXXX")
trial_name="ps-printer-app-trial-${backup_dir##*.}"
trial_data="$trial_name-data"
trial_spool="$trial_name-spool"
printf '%s\n' "Old container: $old_container" "Old service: $old_service" \
    "Old image: $old_image" "Old data volume: $old_data" \
    "Old spool volume: $old_spool" "Trial: $trial_name" > "$backup_dir/deployment.txt"
printf 'Backup: %s\n' "$backup_dir"
cat "$backup_dir/deployment.txt"

if [ -n "$old_service" ]; then
    systemctl --user stop "$old_service"
else
    podman stop "$old_container"
fi
```

Confirm no other container or host process writes to either volume.
Keep the old service stopped throughout the trial. Keep the backup
directory private because it may contain print data.

```sh
snapshot_volume() (
    writers=$(podman ps -q --filter "volume=$1")
    if [ -n "$writers" ]; then
        printf 'Volume still in use: %s\n' "$1" >&2
        exit 1
    fi
    source=$(podman volume inspect --format '{{.Mountpoint}}' "$1")
    podman unshare tar --acls --xattrs --numeric-owner --one-file-system \
        -cf - -C "$source" . > "$2"
)
restore_volume() (
    if podman volume exists "$1"; then
        printf 'Volume already exists: %s\n' "$1" >&2
        exit 1
    else
        test "$?" -eq 1 || exit 1
    fi
    podman volume create "$1"
    # Consume Podman's first-mount initialization at an unused image path.
    podman run --rm --pull=never --network=none --cap-drop=ALL \
        -v "$1:/ps-printer-app-restore-$1" --entrypoint /bin/true "$old_image"
    destination=$(podman volume inspect --format '{{.Mountpoint}}' "$1")
    contents=$(podman unshare find "$destination" -mindepth 1 -maxdepth 1 -print -quit)
    if [ -n "$contents" ]; then
        printf 'Expected an empty restore volume: %s\n' "$1" >&2
        exit 1
    fi
    podman unshare tar --acls --xattrs --numeric-owner --same-owner \
        -xpf - -C "$destination" < "$2"
)

snapshot_volume "$old_data" "$backup_dir/data.tar"
snapshot_volume "$old_spool" "$backup_dir/spool.tar"
restore_volume "$trial_data" "$backup_dir/data.tar"
restore_volume "$trial_spool" "$backup_dir/spool.tar"
```

#### Start and verify the trial

For Quadlet, run this from the source directory for the new image. The
trial uses its own unit and container names and stays out of login
auto-start. Check that port 8000 is free before starting. The `:U`
options in the new unit adjust ownership on the two trial volumes.
Use the host policy configuration you selected for this deployment.

```sh
quadlet_dir="${XDG_CONFIG_HOME:-$HOME/.config}/containers/systemd"
trial_unit="$quadlet_dir/$trial_name.container"
mkdir -p "$quadlet_dir"
if podman container exists "$trial_name"; then
    printf 'Container already exists: %s\n' "$trial_name" >&2
    exit 1
else
    test "$?" -eq 1 || exit 1
fi
(
    set -C
    sed -e "s|^Image=.*|Image=$new_id|" \
        -e 's/^Network=host$/Pull=never\n&/' \
        -e "s|^ContainerName=.*|ContainerName=$trial_name|" \
        -e "s|^Volume=ps-printer-app-data:|Volume=$trial_data:|" \
        -e "s|^Volume=ps-printer-app-spool:|Volume=$trial_spool:|" \
        -e '/^\[Install\]/,$d' \
        packaging/quadlet/ps-printer-app.container > "$trial_unit"
)
```

On enforcing SELinux hosts, apply the [app-specific policy](#selinux-discovery)
to `$trial_unit` before starting it.

```sh
systemctl --user daemon-reload
systemctl --user start "$trial_name.service"
```

For direct Podman, use the [deployment command below](#rootless-podman-without-quadlet)
with `$trial_name` after `--name`, `$trial_data` and `$trial_spool` as
the two volume sources, and the pinned `$new_id` as the image. Keep
`:U` on the two trial volumes and use `--pull=never`.

```sh
podman container inspect --format '{{.Image}} {{range .Mounts}}{{if eq .Type "volume"}}{{println .Destination .Name}}{{end}}{{end}}' "$trial_name"
```

Confirm the image ID and both volume names match the trial. An upgraded
`ppd` directory may keep mode `0755` under your UID and GID instead of
the image's `2775` and group `lp`. [Check that the app can write to it](#check-printing-discovery-and-persistence).
Check the old queues and custom PPDs, save a queue change and print a test
page. Restart with `systemctl --user restart "$trial_name.service"`
or `podman restart "$trial_name"`. Verify the same queue UUIDs, the
saved change, and a second test print. Keep the old deployment stopped
if you make the trial permanent.

#### Roll back an upgrade

If the trial is running, drain it and stop its unit or container. Use
the **trial** name with `systemctl --user stop` or `podman stop`,
respectively. If it never started, go straight to the original service
or container. If the shell closed, substitute the names recorded in
`deployment.txt` for the variables below.
Keep its volumes if you need to recover settings or PPDs added since
the backup.

If the original pair is intact, start the original service with
`systemctl --user start "$old_service"`, or start the original direct
container with `podman start "$old_container"`. Switching images on
the migrated volumes can leave the old UID unable to write.

If the original volumes were changed or lost, restore **both** archives
into fresh named volumes in the same rootless namespace. For example,
while the shell variables and `restore_volume` function above are
still set:

```sh
recovery_data="$trial_name-recovery-data"
recovery_spool="$trial_name-recovery-spool"
restore_volume "$recovery_data" "$backup_dir/data.tar"
restore_volume "$recovery_spool" "$backup_dir/spool.tar"
```

Recreate the old deployment from its saved launch configuration and
`$old_image`, with a free container name and the two restored mounts.
Use the old mount options. Leave `:U` off the restored volumes so the
old numeric ownership remains intact. A restored snapshot contains
the queues, settings and jobs present at backup time. Verify that the
old version can save a new setting and print, then restart and verify
both again.

### Rootless Podman with systemd Quadlet

Use a user session with Quadlet and cgroups v2. Build the image locally
and set `Image=` in the installed copy to match. The registry's
`latest` tag may refer to a different build.

```sh
quadlet_dir="${XDG_CONFIG_HOME:-$HOME/.config}/containers/systemd"
podman build -f Containerfile -t localhost/ps-printer-app:local . &&
mkdir -p "$quadlet_dir" &&
(
    set -C
    sed -e 's|^Image=.*|Image=localhost/ps-printer-app:local|' \
        -e 's/^Network=host$/Pull=never\n&/' \
        packaging/quadlet/ps-printer-app.container \
        > "$quadlet_dir/ps-printer-app.container"
)
```

On enforcing SELinux hosts, apply the [app-specific policy](#selinux-discovery)
to the installed unit before starting it.

```sh
systemctl --user daemon-reload &&
systemctl --user start ps-printer-app.service &&
systemctl --user status ps-printer-app.service
```

Install this unit only in the **user** manager. It supplies your UID
and GID through `%U` and `%G`. Quadlet processes `WantedBy=default.target`
during reload. Without lingering, the service starts when you log in
and stops when your last session ends. To keep it running from boot
without a login, enable lingering once:

```sh
sudo loginctl enable-linger "$USER"
loginctl show-user "$USER" -p Linger
```

The first start can take several minutes while Podman prepares the
image for your user namespace. With Podman 4 on slow disks it can take
much longer, once per user. The unit has no startup deadline.
The unit can become active before the web interface responds.
Check progress from another terminal with
`journalctl --user -fu ps-printer-app.service`. To verify which image
is running, compare the two IDs.

```sh
podman image inspect --format '{{.Id}}' localhost/ps-printer-app:local
podman container inspect --format '{{.Image}}' ps-printer-app
```

### Rootless Podman without Quadlet

To run without systemd, use the same identity, mounts and security
options as the Quadlet. The `U` option gives your user ownership of
the runtime directory and of the two named volumes, which only this
application uses. Don't add `U` to bind mounts of host directories
that other programs use, such as a shared PPD collection. As with the
Quadlet, the first start can take several minutes. On enforcing
SELinux hosts, apply the [app-specific policy](#selinux-discovery)
before running the container.

```sh
podman build -f Containerfile -t localhost/ps-printer-app:local . &&
podman run -d --pull=never --name ps-printer-app --network host --cap-drop=ALL \
    --userns=keep-id --user "$(id -u):$(id -g)" --group-add lp \
    --tmpfs /run/ps-printer-app:rw,U,mode=0700 \
    -v /run/dbus/system_bus_socket:/run/dbus/system_bus_socket:ro \
    -v ps-printer-app-data:/var/lib/ps-printer-app:U \
    -v ps-printer-app-spool:/var/spool/ps-printer-app:U \
    localhost/ps-printer-app:local
```

### Rootful Docker on Linux

Use a regular account with access to the Docker daemon. Running the
whole command as root would select UID 0 for the application.
The temporary mount hides the image's working directory. Give it the
same UID and GID as the application so it can write there.

On hosts whose system bus enforces AppArmor rules, load the app-specific
profile for discovery. Check for the mediation message with
`sudo journalctl -b -u dbus.service -g 'AppArmor D-Bus mediation is enabled'`.
If the message is absent, check actual queue discovery and the audit log.
A denied system-bus `Hello` call under `docker-default` indicates this
failure. The profile was verified on Ubuntu 24.04 and 26.04 and on
Linux Mint 22.3 with images built from the Containerfile. It allows
system-bus traffic needed by Avahi and allows the runtime to stop the
container cleanly.

```sh
sudo install -m 0644 packaging/apparmor/docker-ps-printer-app /etc/apparmor.d/ &&
sudo apparmor_parser -r -W /etc/apparmor.d/docker-ps-printer-app
```

Add `--security-opt apparmor=docker-ps-printer-app` to the launch command
before the image name. After startup, check the active profile with
`docker inspect --format '{{.AppArmorProfile}}' ps-printer-app`.

The command below is for a first installation. For an existing Docker
deployment, use the [Docker upgrade procedure](#copy-first-upgrades-with-docker)
instead.

On enforcing SELinux hosts, follow the
[Docker SELinux prerequisites](#selinux-discovery) before starting.

```sh
docker build -f Containerfile -t ps-printer-app:local . &&
docker run -d --pull=never --name ps-printer-app --network host --cap-drop=ALL \
    --user "$(id -u):$(id -g)" --group-add lp \
    --tmpfs "/run/ps-printer-app:rw,uid=$(id -u),gid=$(id -g),mode=0700" \
    -v /run/dbus/system_bus_socket:/run/dbus/system_bus_socket:ro \
    -v ps-printer-app-data:/var/lib/ps-printer-app \
    -v ps-printer-app-spool:/var/spool/ps-printer-app \
    ps-printer-app:local
```

### Copy-first upgrades with Docker

Run these steps on the local rootful Docker host as a regular user
with Docker access. They assume GNU tar, two private local volumes,
no user namespace remapping and a container that survives `docker stop`.
For bind mounts, shared storage or volume plugins, use your storage
provider's backup procedure. Reading the volume directories and
restoring ownership require `sudo`.

Build the new image under a separate tag, for example
`docker build -f Containerfile -t ps-printer-app:trial .`. Record the
queues and UUIDs, drain jobs and pause new submissions. Prevent automatic
restarts and make sure no host process writes to either volume. Allow
space for both archives and both copies.

Start a separate `sh` and run one block at a time in that shell. Set the
old container name and the new image tag. Save the printed backup path.
Keep it private because the archives can contain print data.

```sh
set -eu
old_container=ps-printer-app
new_image=ps-printer-app:trial

old_id=$(docker container inspect -f '{{.Id}}' "$old_container")
if [ "$(docker container inspect -f '{{.HostConfig.AutoRemove}}' "$old_id")" != false ]; then
    echo 'Rollback requires a persistent container. Check for --rm.' >&2
    exit 1
fi
mounts=$(docker container inspect -f '{{range .Mounts}}{{if eq .Type "volume"}}{{println .Destination .Name}}{{end}}{{end}}' "$old_id")
mounted_volume() {
    printf '%s\n' "$mounts" | awk -v path="$1" '$1 == path { print $2 }'
}
old_data=$(mounted_volume /var/lib/ps-printer-app)
old_spool=$(mounted_volume /var/spool/ps-printer-app)
if [ -z "$old_data" ] || [ -z "$old_spool" ] || [ "$old_data" = "$old_spool" ]; then
    printf 'Expected separate named data and spool volumes.\n' >&2
    exit 1
fi
new_id=$(docker image inspect --format '{{.Id}}' "$new_image")
old_image=$(docker container inspect -f '{{.Image}}' "$old_id")
check_volumes() {
    for volume in "$old_data" "$old_spool"; do
        config=$(docker volume inspect -f '{{.Driver}} {{len .Options}}' "$volume")
        if [ "$config" != 'local 0' ]; then
            echo "Expected a plain local volume: $volume" >&2
            exit 1
        fi
        users=$(docker ps --no-trunc -q --filter "volume=$volume")
        if [ -n "$users" ] && [ "$users" != "$1" ]; then
            echo "Volume in use: $volume" >&2
            exit 1
        fi
    done
}
check_volumes "$old_id"
backup_dir=$(mktemp -d "$HOME/ps-printer-app-docker-upgrade.XXXXXXXX")
trial_name="ps-printer-app-trial-${backup_dir##*.}"
names=$(docker ps -a --format '{{.Names}}')
volumes=$(docker volume ls -q)
if printf '%s\n' "$names" | grep -Fxq "$trial_name" ||
   printf '%s\n' "$volumes" | grep -Fxq -e "$trial_name-data" -e "$trial_name-spool"; then
    echo 'Trial container or volume already exists.' >&2
    exit 1
fi
printf '%s\n' "Original: $old_container" "Old image: $old_image" \
    "Data: $old_data" "Spool: $old_spool" "Trial: $trial_name" \
    "New image: $new_id" > "$backup_dir/deployment.txt"
printf 'Backup: %s\n' "$backup_dir"
cat "$backup_dir/deployment.txt"
sudo -v
docker stop "$old_id"
check_volumes ''
for part in data spool; do
    if [ "$part" = data ]; then volume=$old_data; else volume=$old_spool; fi
    source=$(docker volume inspect --format '{{.Mountpoint}}' "$volume")
    sudo tar --acls --xattrs --numeric-owner --one-file-system \
        -cpf "$backup_dir/$part.tar" -C "$source" .
    docker volume create "$trial_name-$part"
    dest=$(docker volume inspect --format '{{.Mountpoint}}' "$trial_name-$part")
    sudo tar --acls --xattrs --numeric-owner --same-owner -xpf "$backup_dir/$part.tar" -C "$dest"
    sudo chown -R "$(id -u):$(id -g)" "$dest"
done
echo 'Both trial volumes are ready.'
```

**If a step fails**, stop here. Use `docker ps -a` and the names in
`deployment.txt` if the shell exited. If the original is still running,
leave it running. Otherwise, stop any running trial and restart the
original with `docker start` and its saved name. A failed copy may leave
partial volumes. Use a fresh pair for the next attempt.

Continue only after both copies are ready. The `chown` changes the
copies to the UID and GID of the new container. The original volumes
retain their ownership, including UID 1001 from earlier images.

Before running the trial, add the same [AppArmor option](#rootful-docker-on-linux)
or [SELinux type](#selinux-discovery) used for discovery on this host
before the image ID. The example uses the runtime defaults otherwise.

```sh
docker run -d --pull=never --name "$trial_name" --network host --cap-drop=ALL \
    --user "$(id -u):$(id -g)" --group-add lp \
    --tmpfs "/run/ps-printer-app:rw,uid=$(id -u),gid=$(id -g),mode=0700" \
    -v /run/dbus/system_bus_socket:/run/dbus/system_bus_socket:ro \
    -v "$trial_name-data:/var/lib/ps-printer-app" \
    -v "$trial_name-spool:/var/spool/ps-printer-app" \
    "$new_id"
```

Check the old queues and UUIDs, save a queue change and
[verify discovery and printing](#check-printing-discovery-and-persistence)
using the trial name. Restart with `docker restart "$trial_name"` and
check again, including the saved change.

To roll back, stop the trial and start the old container on its
original volumes:

```sh
docker stop "$trial_name"
docker start "$old_container"
```

After rollback, confirm that a new setting survives a restart and
printing still works. Changes made during the trial stay on the copies.
If you keep the trial, retain the old container, image, original
volumes and archives until you have accepted the upgrade.

### Optional devices and PPDs

The Quadlet maps `/dev/bus/usb` if it exists when the user manager
loads the unit and skips it otherwise. For `podman run`, add
`--device /dev/bus/usb:/dev/bus/usb:rwm` before the image name.

**USB printers with Podman.** The application opens the printer as
your user. Distributions create USB printer device nodes as `root:lp`
with mode 0664, and the container's `lp` group is not the host's, so
the printer is not listed and jobs never start. Give your user the
printer nodes with a udev rule:

```sh
echo 'SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ENV{ID_USB_INTERFACES}=="*:0701??:*", OWNER="'"$USER"'"' |
    sudo tee /etc/udev/rules.d/70-ps-printer-app-usb.rules &&
sudo udevadm control --reload &&
sudo udevadm trigger --subsystem-match=usb --action=change
```

If a USB printer is missing after reconnecting it, restart the Quadlet
with `systemctl --user restart ps-printer-app.service` to rebuild the
device mapping. With direct Podman, stop and recreate the container
using the same data and spool volumes if the old device mapping is stale.

**USB printers with Docker.** If the host gives printer nodes to
`lp` and that group has the same numeric GID as the image's group,
`--group-add lp` can grant access to the device. To allow newly
connected USB printer nodes, add these options before the image name
in place of `--device`:

```sh
    -v /dev/bus/usb:/dev/bus/usb -v /run/udev:/run/udev:ro \
    --device-cgroup-rule='c 189:* rmw' \
```

If a job was sent while the printer was off and the application
restarted before the printer came back, the queue stays paused. Resume
it with `podman exec ps-printer-app ps-printer-app resume -d QUEUE`
(or `docker exec ...`). The job that was printing at that time stays
in the processing state; send it again.

To supply an existing PPD collection, add
`-v /path/to/my/ppds:/usr/share/ppd/custom:ro` before the image name.

### Check printing, discovery and persistence

1. Open <http://localhost:8000/> and choose **Add Printer**. The
   administration pages only accept connections from the application
   host itself. On a headless host, forward the port first, for example
   `ssh -L 8000:localhost:8000 user@host`, and open the same address.
   Give the queue a unique name. If your raw TCP PostScript printer
   isn't listed, choose **Network Printer** under **Device**. In
   **Hostname/IP Address**, enter the printer's hostname or IP address
   without the `socket://` prefix. For example, use `192.0.2.10` for
   the default port (9100) or `192.0.2.10:9101` if the printer uses
   port 9101. Under **Driver Name**, select the matching driver, for
   example **Generic PostScript Printer (en)**. For a custom driver,
   upload its PPD with **Add PPD Files** on the home page (button
   **Add PPDs**) before creating the queue. It then appears in the
   driver list with the suffix `- USER-ADDED`. **Print Test Page** on
   the printer's page sends a quick test job.
2. From a second machine on the same network, run
   `avahi-browse -rt _ipp._tcp` with Avahi installed. Look for the
   queue on the application host, port 8000. Check the resource path
   (`rp`) and note the queue UUID so you can identify it after restart.
   The physical printer may also advertise its own service.
   Print a test page from the second machine through the application's
   queue. Check that the web interface shows a completed job and
   that the page reached the printer.
3. Restart with `systemctl --user restart ps-printer-app.service`,
   `podman restart ps-printer-app` or `docker restart ps-printer-app`,
   depending on your installation. Check that the queue and any uploaded
   PPD are still available. Find the same queue UUID and print from
   the second machine again without re-adding the printer.

If discovery fails, check host Avahi, the host firewall (UDP 5353 and
TCP 8000), multicast DNS on the LAN and the
service journal or `podman logs ps-printer-app` / `docker logs ps-printer-app`.
For `Unable to initialize DNS-SD: Access denied`, check the running
process label and [SELinux configuration](#selinux-discovery) on an
enforcing host. Check the host logs for SELinux
(`sudo ausearch -m avc,user_avc -ts recent`) or AppArmor denials.
On AppArmor hosts with auditd, check for `USER_AVC` records in
`/var/log/audit/audit.log` as well as kernel messages. Compare the
active profile or label with the examples above.

If jobs fail or queues disappear, check write access as the running
container's user. For Podman and Quadlet, for example:

```sh
podman exec ps-printer-app sh -ec '
    for dir in /run/ps-printer-app /var/lib/ps-printer-app \
               /var/lib/ps-printer-app/ppd /var/spool/ps-printer-app; do
        test -d "$dir" && test -w "$dir" || { printf "Cannot write %s\n" "$dir" >&2; exit 1; }
    done
'
podman exec ps-printer-app cat /proc/self/mountinfo | grep ' /run/ps-printer-app .* - tmpfs '
```

Use the trial name during an upgrade, or `docker exec` for Docker.
With an older Podman launch command using `/var/run/ps-printer-app`,
`podman inspect` can warn about the destination even when Linux has
mounted the tmpfs at `/run/ps-printer-app`. The checks above show the
effective mount and whether the process can write to the directories.

To recover a Podman upgrade, use the
[rollback procedure](#roll-back-an-upgrade). With Docker, stop the
trial and restart the old deployment with the original pair, or
restore both backups into fresh volumes and recreate the old
container with its saved configuration. Verify a saved change and
print delivery after restarting.

### Notes for maintainers

The Containerfile builds against libcups 3 and pins PAPPL to
[`48463f7`](https://github.com/michaelrsweet/pappl/commit/48463f7b8c2d78cf812a8ae27c34e76d3c4a6753).
The app also supports CUPS 2. The OCI smoke test checks for HTTP 200
on two separate connections. Testing queue advertisement requires a
host running Avahi and a second client on the LAN. When changing
users, groups, mounts or security options, keep the Quadlet, both run
examples, `packaging/apparmor/docker-ps-printer-app` and
`packaging/selinux/ps_printer_app.cil` in sync.
Repeat the print and restart checks with a UID other than 1001, on an
SELinux host and on Ubuntu with Docker.

---

## THE ROCK (OCI CONTAINER IMAGE)

### Install from the GitHub Container Registry

#### Prerequisites

**Docker Installed**: Ensure Docker is installed on your system. You can download it from the [official Docker website](https://www.docker.com/get-started).

#### Step-by-Step Guide

To pull the `ps-printer-app` image from the GitHub Container Registry, run the following command:
```sh
  sudo docker pull ghcr.io/openprinting/ps-printer-app:latest
```

Create a Docker volume:
```sh
  sudo docker volume create ps-printer-app
```

To run the container after pulling the image from the GitHub Container Registry, use:
```sh
  sudo docker run -d \
      --name ps-printer-app \
      --network host \
      -e PORT=<port> \
      -v ps-printer-app:/var/lib/ps-printer-app \
      -v /dev/bus/usb:/dev/bus/usb:ro \
      --device-cgroup-rule='c 189:* rmw' \
      ghcr.io/openprinting/ps-printer-app:latest
```

- `PORT` is an optional environment variable used to start the printer-app on a specified port. If not provided, it will start on the default port 8000 or, if port 8000 is busy, on 8001 and so on.
- **The container must be started in `--network host` mode** to allow the Printer-Application instance inside the container to access and discover printers available in the local network where the host system is in.
- Alternatively using the internal network of the Docker instance (`-p <port>:8000` instead of `--network host -e PORT=<port>`) only gives access to local printers running on the host system itself.
- `-v ps-printer-app:/var/lib/ps-printer-app` maps a volume for persistent storage.
- The following volume and device settings are crucial for USB printer access:
  - `-v /dev/bus/usb:/dev/bus/usb:ro` mounts the host's USB device directory read-only inside the container for USB printer access.
  - `--device-cgroup-rule='c 189:* rmw'` allows the container to read, write, and mknod to USB devices.

### Setting up and running a ps-printer-app container locally

#### Prerequisites

**Docker Installed**: Ensure Docker is installed on your system. You can download it from the [official Docker website](https://www.docker.com/get-started) or from the Snap Store:
```
sudo snap install docker
```

**Rockcraft**: Rockcraft should be installed. You can install Rockcraft using the following command:
```sh
  sudo snap install rockcraft --classic
```

**Skopeo**: Skopeo should be installed to compile `*.rock` files into Docker images. It comes bundled with Rockcraft, so no separate installation is required.

#### Step-by-Step Guide

**Build the ps-printer-app Rock**

The first step is to build the Rock from the `rockcraft.yaml`. This image will contain all the configurations and dependencies required to run ps-printer-app.

Open your terminal and navigate to the directory containing your `rockcraft.yaml` (base directory of this package), then run the following command:
```sh
  rockcraft pack -v
```

**Compile to Docker image**

Once the rock is built, you need to compile a docker image from it:
```sh
  sudo rockcraft.skopeo --insecure-policy copy oci-archive:<rock_image> docker-daemon:ps-printer-app:latest
```

Create a Docker volume:
```sh
  sudo docker volume create ps-printer-app
```

**Run the ps-printer-app Docker Container**

```sh
  sudo docker run -d \
      --name ps-printer-app \
      --network host \
      -e PORT=<port> \
      -v ps-printer-app:/var/lib/ps-printer-app \
      -v /dev/bus/usb:/dev/bus/usb:ro \
      --device-cgroup-rule='c 189:* rmw' \
      ps-printer-app:latest
```
- `PORT` is an optional environment variable used to start the printer-app on a specified port. If not provided, it will start on the default port 8000 or, if port 8000 is busy, on 8001 and so on.
- **The container must be started in `--network host` mode** to allow the Printer-Application instance inside the container to access and discover printers available in the local network where the host system is in.
- Alternatively using the internal network of the Docker instance (`-p <port>:8000` instead of `--network host -e PORT=<port>`) only gives access to local printers running on the host system itself.
- `-v ps-printer-app:/var/lib/ps-printer-app` maps a volume for persistent storage.
- The following volume and device settings are crucial for USB printer access:
  - `-v /dev/bus/usb:/dev/bus/usb:ro` mounts the host's USB device directory read-only inside the container for USB printer access.
  - `--device-cgroup-rule='c 189:* rmw'` allows the container to read, write, and mknod to USB devices.

#### Setting up

Enter the web interface:
```
http://localhost:<port>/
```
Use the web interface to add a printer. Supply a name, select the
discovered printer, then select automatic driver selection or choose a
make and model. Also set the installed accessories, loaded media and
the option defaults. Accessory configuration and option defaults can
also often get polled from the printer.

<!-- Begin Included Components -->
## Included Components
  - pappl v1.4.9
  - qpdf v11.10.1
  - ghostscript ghostpdl-10.05.1rc1_test002
  - cups v2.4.12
  - libcupsfilters 2.1.1
  - libppd 2.1.1
  - cups-filters 2.0.1
  - pyppd release-1-1-0
  - foomatic-db 20240504
  - hplip debian/3.22.10+dfsg0-8
<!-- End Included Components -->

## BUILDING WITHOUT PACKAGING OR INSTALLATION

You can also do a "quick-and-dirty" build without snapping and without
needing to install [PAPPL](https://www.msweet.org/pappl),
[cups-filters 2.x](https://github.com/OpenPrinting/cups-filters), and
[pappl-retrofit](https://github.com/OpenPrinting/pappl-retrofit) into
your system. You need a directory with the latest GIT snapshot of
PAPPL, the latest GIT snapshot of cups-filters, and the latest GIT
snapshot of pappl-retrofit (master branches of each). They all need to
be compiled (`./autogen.sh; ./configure; make`), installing not
needed. Also install the header files of all needed libraries
(installing "libcups2-dev" should do it).

In the directory with ps-printer-app.c run the command line

```
gcc -o ps-printer-app ps-printer-app.c $PAPPL_SRC/pappl/libpappl.a $CUPS_FILTERS_SRC/.libs/libppd.a $CUPS_FILTERS_SRC/.libs/libcupsfilters.a $PAPPL_RETROFIT_SRC/.libs/libpappl-retrofit.a -ldl -lpthread  -lppd -lcups -lavahi-common -lavahi-client -lgnutls -ljpeg -lpng16 -ltiff -lz -lm -lusb-1.0 -lpam -lqpdf -lstdc++ -I. -I$PAPPL_SRC/pappl -I$CUPS_FILTERS_SRC/ppd -I$CUPS_FILTERS_SRC/cupsfilters -I$PAPPL_RETROFIT_SRC/pappl/retrofit -L$CUPS_FILTERS_SRC/.libs/ -L$PAPPL_RETROFIT_SRC/.libs/
```

There is also a Makefile, but this needs PAPPL, cups-filters 2.x, and
pappl-retrofit to be installed into your system.

Run

```
./ps-printer-app --help
```

When running the non-snapped version, by default, PPD files are
searched for in

```
/usr/share/ppd/
/usr/lib/cups/driver/
/var/lib/ps-printer-app/ppd/
```

The last path is used when adding PPD files using the "Add PPD files"
page in the web interface.

You can set the `PPD_PATHS` environment variable to search other
places instead:

```
PPD_PATHS=/path/to/my/ppds:/my/second/place ./ps-printer-app server
```

Simply put a colon-separated list of any amount of paths into the
variable, always the last being used by the "Add PPD files"
page. Creating a wrapper script is recommended.

This Printer Application uses CUPS' backends and not PAPPL's, meaning
that for USB printers CUPS' USB quirk workarounds for compatibility
problems are used, network printers can also be used with IPP, IPPS,
and LPD protocols, and SNMP printer discovery is configurable.

USB Quirk rules in `/usr/share/cups/usb` and the `/etc/cups/snmp.conf`
file can get edited if needed.

Make sure you have CUPS (at least its backends) installed.

You also need Ghostscript to print PDF jobs.

For access to the test page `testpage.ps` use the TESTPAGE_DIR
environment variable:

```
TESTPAGE_DIR=`pwd` PPD_PATHS=/path/to/my/ppds:/my/second/place ./ps-printer-app server
```

or for your own creation of a test page (PostScript, PDF, PNG, JPEG,
Apple Raster, PWG Raster):

```
TESTPAGE=/path/to/my/testpage/my_testpage.ps PPD_PATHS=/path/to/my/ppds:/my/second/place ./ps-printer-app server
```

## LEGAL STUFF

The PostScript Printer Application is Copyright © 2020 by Till Kamppeter.

It is derived from the HP PCL Printer Application, a first working model of
a raster Printer Application using PAPPL. It is available here:

https://github.com/michaelrsweet/hp-printer-app

The HP PCL Printer Application is Copyright © 2019-2020 by Michael R Sweet.

This software is licensed under the Apache License Version 2.0 with an exception
to allow linking against GPL2/LGPL2 software (like older versions of CUPS).  See
the files "LICENSE" and "NOTICE" for more information.
