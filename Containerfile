FROM fedora:41 AS builder

RUN dnf install -y 'dnf-command(builddep)' \
    && dnf --enablerepo=\*source* builddep -y libcupsfilters libppd \
    && dnf install -y \
    gcc \
    gcc-c++ \
    make \
    which \
    autoconf \
    automake \
    libtool \
    gettext-devel \
    pkgconf-pkg-config \
    git \
    cups-devel \
    libjpeg-turbo-devel \
    libpng-devel \
    libtiff-devel \
    libjxl-devel \
    libexif-devel \
    libusb1-devel \
    avahi-devel \
    gnutls-devel \
    pam-devel \
    qpdf-devel \
    poppler-devel \
    zlib-devel \
    foomatic-db \
    foomatic-db-ppds \
    && dnf clean all

WORKDIR /build

RUN git clone --depth 1 --recurse-submodules https://github.com/OpenPrinting/libcups.git \
    && cd libcups \
    && ./configure --prefix=/usr --libdir=/usr/lib64 \
    && make -j$(nproc) \
    && make install

RUN pappl_revision=48463f7b8c2d78cf812a8ae27c34e76d3c4a6753 \
    && git init pappl \
    && cd pappl \
    && git fetch --depth 1 https://github.com/michaelrsweet/pappl.git "$pappl_revision" \
    && git checkout --detach FETCH_HEAD \
    && test "$(git rev-parse HEAD)" = "$pappl_revision" \
    && ./configure --prefix=/usr --libdir=/usr/lib64 --enable-libusb --with-dnssd=avahi \
    && make -j$(nproc) \
    && make install

RUN git clone --depth 1 --recurse-submodules https://github.com/michaelrsweet/pdfio.git \
    && cd pdfio \
    && ./configure --prefix=/usr --libdir=/usr/lib64 \
    && make -j$(nproc) \
    && make install

RUN git clone --depth 1 https://github.com/OpenPrinting/libcupsfilters.git \
    && cd libcupsfilters \
    && ./autogen.sh \
    && ./configure --prefix=/usr --libdir=/usr/lib64 --disable-mutool \
    && make -j$(nproc) \
    && make install

RUN git clone --depth 1 https://github.com/OpenPrinting/libppd.git \
    && cd libppd \
    && ./autogen.sh \
    && ./configure --prefix=/usr --libdir=/usr/lib64 --disable-mutool \
    && make -j$(nproc) \
    && make install

RUN git clone --depth 1 https://github.com/OpenPrinting/pappl-retrofit.git \
    && cd pappl-retrofit \
    && ./autogen.sh \
    && ./configure --prefix=/usr --libdir=/usr/lib64 \
    && make -j$(nproc) \
    && make install

# Stage the HP PostScript collection and its legacy CUPS filter.
RUN git clone --depth 1 --branch 'debian/3.22.10+dfsg0-8' \
        https://salsa.debian.org/printing-team/hplip.v2.git hplip \
    && test "$(git -C hplip rev-parse HEAD)" = b08769147ef6e54da23a76645d6b8e6182717857 \
    && ppd_dir=/build/rootfs/usr/share/ppd/hplip-ps \
    && filter_dir=/build/rootfs/usr/lib/cups/filter \
    && license_dir=/build/rootfs/usr/share/licenses/ps-printer-app-hplip \
    && install -d "$ppd_dir" "$filter_dir" "$license_dir" \
    && touch hplip/prnt/hpps/config.h \
    && gcc -o hplip/prnt/hpps/hpps hplip/prnt/hpps/*.c -lcups \
    && install -m 0755 hplip/prnt/hpps/hpps "$filter_dir/hpps" \
    && install -m 0644 hplip/prnt/ps/*.ppd "$ppd_dir/" \
    && install -m 0644 hplip/COPYING hplip/debian/copyright "$license_dir/"

# Supplement the Fedora Foomatic collection with the missing PostScript PPDs.
RUN git clone --depth 1 --branch 20240504 --filter=blob:none --no-checkout \
        https://github.com/OpenPrinting/foomatic-db.git foomatic-db \
    && test "$(git -C foomatic-db rev-parse HEAD)" = eaad4c0d2406d4cd38a6d15e5dc93d1bc8358c30 \
    && set -- \
        NRG/PS/NRG-IM_370_PS.ppd \
        NRG/PS/NRG-IM_460_PS.ppd \
        Oki/OKB430_a.ppd \
        Oki/OKB440_a.ppd \
        Oki/OKC321_a110.ppd \
        Oki/OKC331_a110.ppd \
        Oki/OKC531_a110.ppd \
        Ricoh/PS/Generic_PS_Printer.ppd \
        Ricoh/PS/Ricoh-IM_370F_JPN.ppd \
        Ricoh/PS/Ricoh-IM_370_PS.ppd \
        Ricoh/PS/Ricoh-IM_460FTL_PS.ppd \
        Ricoh/PS/Ricoh-IM_460F_JPN.ppd \
        Ricoh/PS/Ricoh-IM_460_PS.ppd \
    && { printf '/COPYING\n'; printf '/db/source/PPD/%s\n' "$@"; } \
        | git -C foomatic-db sparse-checkout set --no-cone --stdin \
    && git -C foomatic-db checkout --detach \
    && ppd_dir=/build/rootfs/usr/share/ppd/foomatic-supplement \
    && for ppd do \
        install -d "$ppd_dir/${ppd%/*}" \
            && install -m 0644 "foomatic-db/db/source/PPD/$ppd" "$ppd_dir/$ppd" \
            || exit 1; \
    done \
    && license_dir=/build/rootfs/usr/share/licenses/ps-printer-app-foomatic \
    && install -d "$license_dir" \
    && install -m 0644 foomatic-db/COPYING "$license_dir/COPYING"

COPY . /build/ps-printer-app
WORKDIR /build/ps-printer-app
RUN make -j$(nproc) && make install DESTDIR=/build/rootfs

FROM quay.io/fedora/fedora-minimal:41

RUN microdnf install -y \
    cups \
    cups-libs \
    libusb1 \
    libpng \
    libjpeg-turbo \
    libtiff \
    libjxl \
    libexif \
    avahi-libs \
    gnutls \
    qpdf-libs \
    poppler \
    foomatic-db \
    foomatic-db-ppds \
    shadow-utils \
    && microdnf clean all

COPY --from=builder /usr/lib64/libcups3* /usr/lib64/
COPY --from=builder /usr/lib64/libpappl* /usr/lib64/
COPY --from=builder /usr/lib64/libpdfio* /usr/lib64/
COPY --from=builder /usr/lib64/libcupsfilters* /usr/lib64/
COPY --from=builder /usr/lib64/libppd* /usr/lib64/
COPY --from=builder /usr/lib64/libpappl-retrofit* /usr/lib64/
COPY --from=builder /build/rootfs/ /
# The app's web "Print Test Page" button sends testpage.pdf. The snap and
# rock map pappl-retrofit's copy to this path; do the same here.
COPY --from=builder /usr/share/legacy-printer-app/testpage.pdf /usr/share/ps-printer-app/testpage.pdf

RUN ldconfig

# A host UID can write through the image's lp group. Inherit that group
# in new subdirectories, including those created under the PPD directory.
RUN useradd -r -u 1001 -g lp -d /var/run/ps-printer-app -s /sbin/nologin printer-app \
    && mkdir -p /var/run/ps-printer-app /var/spool/ps-printer-app /var/lib/ps-printer-app/ppd \
    && chown -R 1001:lp /var/run/ps-printer-app /var/spool/ps-printer-app /var/lib/ps-printer-app \
    && chmod 2775 /var/run/ps-printer-app /var/spool/ps-printer-app \
                  /var/lib/ps-printer-app /var/lib/ps-printer-app/ppd

# Fedora reserves some CUPS backends for root. Grant the printer app's group
# access to its own copies while preserving the packaged executables.
ENV BACKEND_DIR=/usr/libexec/ps-printer-app/backend
RUN install -d -m 0755 "$BACKEND_DIR" \
    && cp -a /usr/lib/cups/backend/. "$BACKEND_DIR/" \
    && chgrp lp "$BACKEND_DIR/ipp" "$BACKEND_DIR/lpd" "$BACKEND_DIR/usb" \
    && chmod g+x "$BACKEND_DIR/ipp" "$BACKEND_DIR/lpd" "$BACKEND_DIR/usb"

USER 1001:lp
WORKDIR /var/run/ps-printer-app

EXPOSE 8000

ENTRYPOINT ["/usr/bin/ps-printer-app"]
CMD ["-o", "server-port=8000", "server"]
