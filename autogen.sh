#!/bin/sh
# Run this to generate all the initial makefiles, etc.

srcdir=$(dirname "$0")
PKG_NAME="vcdimager"

DIE=0

(autoconf --version) < /dev/null > /dev/null 2>&1 || {
  echo
  echo "**Error**: You must have \`autoconf' installed."
  echo "Download the appropriate package for your distribution,"
  echo "or get the source tarball at https://www.gnu.org/software/autoconf/"
  DIE=1
}

if grep -Eq '^[[:space:]]*(LT_INIT|AC_PROG_LIBTOOL|AM_PROG_LIBTOOL)\b' "$srcdir/configure.ac"; then
  LIBTOOLIZE=${LIBTOOLIZE:-libtoolize}
  if ! command -v "$LIBTOOLIZE" >/dev/null 2>&1; then
    if command -v glibtoolize >/dev/null 2>&1; then
      LIBTOOLIZE=glibtoolize
    else
      cat >&2 <<'EOF'

**Error**: You must have `libtool` (specifically `libtoolize`) installed.
Install it from your OS package manager or from https://www.gnu.org/software/libtool/
EOF
      DIE=1
    fi
  fi
fi

grep "^AM_GNU_GETTEXT" "$srcdir/configure.ac" >/dev/null && {
  grep "sed.*POTFILES" "$srcdir/configure.ac" >/dev/null || \
  (gettext --version) < /dev/null > /dev/null 2>&1 || {
    echo
    echo "**Error**: You must have \`gettext' installed."
    echo "Download the appropriate package for your distribution,"
    echo "or get it from https://www.gnu.org/software/gettext/"
    DIE=1
  }
}

(automake --version) < /dev/null > /dev/null 2>&1 || {
  echo
  echo "**Error**: You must have \`automake' installed."
  echo "Download the appropriate package for your distribution,"
  echo "or get it from https://www.gnu.org/software/automake/"
  DIE=1
  NO_AUTOMAKE=yes
}

# if no automake, don't bother testing for aclocal
test -n "$NO_AUTOMAKE" || (aclocal --version) < /dev/null > /dev/null 2>&1 || {
  echo
  echo "**Error**: Missing \`aclocal'. The version of \`automake'"
  echo "installed doesn't appear recent enough."
  DIE=1
}

if test "$DIE" -eq 1; then
  exit 1
fi

if test -z "$*"; then
  echo "**Warning**: I am going to run \`configure' with no arguments."
  echo "If you wish to pass any to it, please specify them on the"
  echo "\`$0' command line."
  echo
fi

for coin in $(find "$srcdir" -name configure.ac -print); do
  dr=$(dirname "$coin")
  if test -f "$dr/NO-AUTO-GEN"; then
    echo "skipping $dr -- flagged as no auto-gen"
  else
    echo "processing $dr"
    (
      cd "$dr" || exit 1

      if test ! -f ChangeLog; then
        echo "Run 'make ChangeLog' in maintainer mode for a real ChangeLog!" > ChangeLog
      fi

      # Ensure config.guess and config.sub exist (e.g. from gnu-config or automake)
      am_libdir=$(automake --print-libdir 2>/dev/null)
      for f in config.guess config.sub; do
        if test ! -e "$f"; then
          for d in "$am_libdir" /usr/share/misc /usr/share/gnu-config; do
            if test -n "$d" && test -f "$d/$f"; then
              cp -f "$d/$f" "./$f"
              chmod +x "./$f"
              break
            fi
          done
        fi
      done

      echo "Running autoreconf -fi ..."
      LIBTOOLIZE="${LIBTOOLIZE:-libtoolize}" autoreconf -fi || exit 1
    ) || exit 1
  fi
done

touch "$srcdir/docs/version.texi"
touch "$srcdir/docs/version-vcd-info.texi"
touch "$srcdir/docs/version-vcdxrip.texi"
rm -f "$srcdir/docs/stamp-vti" "$srcdir/docs/stamp-1" "$srcdir/docs/stamp-2"

conf_flags="--enable-maintainer-mode" # --enable-compile-warnings #--enable-iso-c

if test "x$NOCONFIGURE" = "x"; then
  echo "Running $srcdir/configure $conf_flags $* ..."
  "$srcdir/configure" $conf_flags "$@" \
    && echo "Now type \`make' to compile $PKG_NAME"
else
  echo "Skipping configure process."
fi
