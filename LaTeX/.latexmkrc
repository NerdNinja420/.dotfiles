# Pictures are cached by the tikz external library, which shells out to build each one.
# Without -shell-escape the cache is skipped and every compile redraws everything, so pass
# it by default here: vimtex and the command line both read this file.
#
# A run killed partway leaves a zero-byte PDF in the cache beside a checksum that still
# looks valid, and every later run then dies on "reading image file failed". vimtex's
# continuous mode kills runs routinely, so sweep those out before compiling.
$lualatex = 'internal lualatex_swept %O %S';

sub lualatex_swept {
    my $cache = ($aux_dir || '.') . '/tikz';
    foreach my $pdf (glob("$cache/*.pdf")) {
        next if -s $pdf;
        (my $base = $pdf) =~ s/\.pdf$//;
        unlink glob("$base.*");
        warn "latexmkrc: dropped empty figure cache entry $pdf\n";
    }
    return system('lualatex', '-shell-escape', @_);
}
