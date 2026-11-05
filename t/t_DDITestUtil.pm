# License: Public Domain or CC0
# See https://creativecommons.org/publicdomain/zero/1.0/

#
# Shared test utilities and peeking interfaces for Data::Dumper::Interp
#
package t_DDITestUtil;

use t_Common qw/oops/;  # strict, warnings, Data::Dumper::Interp, ...
use feature qw/signatures/;

require Exporter;
use parent 'Exporter';
our @EXPORT = qw/test_addrvis test_addrvis_result parse_addrvis_result
                 get_addrvis_ndigits set_addrvis_ndigits
                 get_addrvis_seen get_addrvis_dec_abbrs
                 get_addrvis_SHARED_MARK get_addrvis_HEX_FIRST
                 get_addrvis_NDIG_USES_HEX
                 get_addrvis_USING_THREADS_SHARED
                /;

BEGIN{
  # Directly re-export the DDI functions so if they are constants
  # dead code can be removed from tests.
  *get_addrvis_SHARED_MARK = *Data::Dumper::Interp::_ADDRVIS_SHARED_MARK;
  *get_addrvis_HEX_FIRST = *Data::Dumper::Interp::_ADDRVIS_HEX_FIRST;
  *get_addrvis_NDIG_USES_HEX = *Data::Dumper::Interp::_ADDRVIS_NDIG_USES_HEX;
  *get_addrvis_USING_THREADS_SHARED = *Data::Dumper::Interp::_USING_THREADS_SHARED;
};

use Data::Dumper::Interp;
sub get_addrvis_ndigits()     { $Data::Dumper::Interp::addrvis_ndigits // oops}
sub set_addrvis_ndigits($nd)  { $Data::Dumper::Interp::addrvis_ndigits = $nd; }
sub get_addrvis_seen()        { $Data::Dumper::Interp::addrvis_seen // oops}
sub get_addrvis_dec_abbrs()   { $Data::Dumper::Interp::addrvis_dec_abbrs // oops}
#sub get_addrvis_SHARED_MARK() { Data::Dumper::Interp::_ADDRVIS_SHARED_MARK() // oops}
#sub get_addrvis_HEX_FIRST()   { Data::Dumper::Interp::_ADDRVIS_HEX_FIRST() // oops}
#sub get_addrvis_NDIG_USES_HEX()   { Data::Dumper::Interp::_ADDRVIS_NDIG_USES_HEX() // oops}


sub parse_addrvis_result($input) {
  # RETURNS ($type, $decimalpart, $hexpart, $has_shared_mark)

  # We don't care where a shared-object marker is as long as it is within the <...>
  $input =~ /\A(.*?)\<(.*)>\z/ or oops "mal-formed addrvis result: ",vis($input);
  my ($type, $rest) = ($1, $2);
  my $has_shared_mark = ($rest =~ s/\Q${\get_addrvis_SHARED_MARK()}\E//g);
  # Currently the order is dec:hex
  my ($dec, $hex) = ($rest =~ /\A(\d+):([0-9a-fA-F]+)\z/)
    or oops "mal-formed addrvis value: ",vis($input);

  return($type, $dec, $hex, $has_shared_mark);
}

sub test_addrvis_result($value, $exp_ndigits, $is_shared, $got) {
  # If $value is undef, accept any value
  my ($decchars, $hexchars) =
    defined($value)
      ? (substr($value, -$exp_ndigits), substr(sprintf("%x",$value), -$exp_ndigits))
      : (qr/\d+/, qr/[a-f0-9]+/i)
    ;
  my $max_lz = $exp_ndigits - 1;

  my ($type, $dec, $hex, $has_shared_mark) = parse_addrvis_result($got);

  if ($is_shared) {
    croak "Expecting shared-data-mark in addrvis result ", vis($got)
      unless $has_shared_mark;
  } else {
    croak "UNEXPECTED shared-data-mark in addrvis result ", vis($got)
      if $has_shared_mark;
  }

  if ($dec !~ /\A0{0,$max_lz}$decchars\z/ ||  $hex !~ /\A0{0,$max_lz}$hexchars\z/) {
    croak "Wrong addrvis(${\u($value)}) result ${\vis($got)} : expecting dec=$decchars hex=$hexchars  (got $dec $hex)\n"
  }
  if (length($dec) > $exp_ndigits) {
    croak "decimal part exceeds $exp_ndigits digits in addrvis result ${\vis($got)}\n";
  }
  if (length($hex) > $exp_ndigits) {
    croak "hex part ${\vis($hex)} exceeds $exp_ndigits digits in addrvis result ${\vis($got)}\n";
  }
  if (wantarray) {
    # Return parsed components to facilitate further checks
    return($type, $dec, $hex, $has_shared_mark);
  }
  return 1;  # e.g. so can do "ok(test(...))";
}

sub test_addrvis($value, $exp_ndigits, $is_shared) {
  my $got = Data::Dumper::Interp::addrvis($value);
  test_addrvis_result($value, $exp_ndigits, $is_shared, $got);
}

1;
