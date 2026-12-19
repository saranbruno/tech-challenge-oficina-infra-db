#!/bin/sh
set -eu

field() {
  perl -MJSON::PP -e '
    local $/;
    open(my $file, "<", $ARGV[0]) or die "$ARGV[0]: $!\n";
    my $value = JSON::PP->new->decode(<$file>)->{$ARGV[1]};
    defined $value && length $value or die "campo $ARGV[1] ausente em $ARGV[0]\n";
    print $value;
  ' "$1" "$2"
}

PGUSER=$(field /secrets/master.json username)
PGPASSWORD=$(field /secrets/master.json password)
APP_USERNAME=$(field /secrets/app.json username)
APP_PASSWORD=$(field /secrets/app.json password)
AUTH_USERNAME=$(field /secrets/auth.json username)
AUTH_PASSWORD=$(field /secrets/auth.json password)
export PGUSER PGPASSWORD APP_USERNAME APP_PASSWORD AUTH_USERNAME AUTH_PASSWORD

psql --no-psqlrc --set=ON_ERROR_STOP=1 --quiet --file=/scripts/provision.sql
