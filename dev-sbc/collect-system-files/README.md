# Copyright 2025-2027 Joseph Brendler
# SPDX-License-Identifier: GPL-3.0-or-later
#

README
collect-system-files replaces dev-sbc/crossbuild-tools
internal tools cb-collect-basic and cb-collect-sensitive with a
separate collect-system-files tool in the eponymous package
dev-util/collect-system-files

vision:
someday, dev-sbc/crossbuild-tools may be generalized to build not just
SBCs and generic amd systems, but any number of named amd64 boards as
well, and at that time, it should become dev-build/joetoo-build-tools

Use case (1): dev-sbc/crossbuild-tools is designed to run on a build-host;
not on every workstation and platform.  Separating this package as
dev-util/collect-system-files allows users to deploy just this tool to
the systems from which sensitive data should be collected, so these
systems can be re-built with a state-of-art stage3.  This is particularly
important for small/slow/small-memory systems that would take way too long
to compile updates to large packages like gcc, llvm, etc. (it should be
faster to just re-build them when the new versions need to be deployed).
Use the "mkimg_sensitive" config, or "mkimg_sensitive_desktop" for a system
with a display manager. On the build host, cb-mkimg copies the result into the
image as custom content.

Use case (2): developers of dev-sbc/crossbuild-tools need to populate the
file system tree at mkenv-files with the system files common across
joetoo systems.  Use the "mkenv_template" config from time to time,
review the result, and copy what is needed into the package. cb-mkenv does not read
the result itself.

Use case (3): a system that is unique, such as a router. Copy the
"mkimg_template" config to a name of your own, such as collect-system-files_private_router.conf,
in /etc/collect-system-files/configs/. The eselect module lists it with the
others. Keep such a config out of this package, because its list of files
describes the setup of one system on your network.

configs provided:
    mkenv_template            files common to joetoo systems (nothing sensitive)
    mkimg_sensitive           what cb-mkimg needs to rebuild one system (private)
    mkimg_sensitive_desktop   the same, plus the display manager (private)
    mkimg_template            collects nothing; copy it to make your own

boot record:
A config with collect_boot_record="yes" also records how the system boots, in
etc/crossbuild-tools/boot_record/ inside the collection. It is for reference:
nothing in it is copied over the image's /boot or /etc/fstab.
    boot/               config.txt, cmdline.txt, joetooEnv.txt etc, if present
    fstab               copy of /etc/fstab
    boot_files          files and links in /boot: size, date, name, link target
    system              board model, running kernel, kernel command line, modules
    packages            firmware, kernel and board packages: version, repository,
                        build date, USE flags that are set

		20260629 - updated to document and configure separate sync_root_src and
    sync_root_dest, to be configured in
    /etc/collect-system-files/collect-system-files.conf -->
				/etc/collect-system-files/configs/collect-system-file_<hostname>.conf

		20270101 - added the boot record; configs are now named for the tool they serve:
    basic is mkenv_template, sensitive is mkimg_sensitive (and no longer collects
    /etc/fstab), sensitive_desktop is mkimg_sensitive_desktop, and template is
    mkimg_template. Removed headless_sbc (use mkimg_sensitive), gmki91_ipv6 and
    ElrondRouterShorewallDnsVpnNtpEtc (now private configs)
