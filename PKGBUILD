# Build in this checkout using makepkg. No remote source archive is needed.
pkgname=noctalia-parental-controls
pkgver=0.2.0
pkgrel=1
pkgdesc='Family schedule and optional session monitor for Noctalia'
arch=('any')
url='https://github.com/lbssousa/noctalia-parental-controls'
license=('MIT')
depends=('noctalia' 'coreutils' 'python' 'systemd')
checkdepends=('lua')

prepare() {
    cp -r "$startdir"/{plugin,backend,tests,examples,LICENSE} "$srcdir/"
}

check() {
    lua tests/test.lua
    python3 -B -m unittest discover -s tests
}

package() {
    install -Dm644 backend/monitor.py "$pkgdir/usr/lib/$pkgname/monitor.py"
    install -Dm644 backend/$pkgname.service "$pkgdir/usr/lib/systemd/system/$pkgname.service"
    local dest="$pkgdir/usr/share/noctalia/plugins/parental-controls"
    install -Dm644 -t "$dest" plugin/{plugin.toml,*.luau}
    install -Dm644 -t "$dest/translations" plugin/translations/*.json
    install -Dm644 LICENSE "$pkgdir/usr/share/licenses/$pkgname/LICENSE"
    install -Dm644 examples/1000.json "$pkgdir/usr/share/doc/$pkgname/examples/1000.json"
}
