# Ensaios com KVM

Use um host Linux com Nix e flakes, Bash, Python 3 e acesso a KVM. Execute os comandos de host na raiz do checkout, como usuário comum. Reserve 4 GiB de RAM por VM Arch e espaço para o Nix store, o disco virtual e as escritas temporárias em `$TMPDIR` (por padrão, /tmp).

~~~sh
tests/kvm.sh check
~~~

O teste abre /dev/kvm, verifica a versão da API e cria e fecha uma VM vazia. Se falhar, registre o erro e use outro executor com KVM disponível. O teste do NixOS também depende de um builder Nix com a característica `kvm`. O script não configura permissões, grupos nem o daemon.

## NixOS

~~~sh
nix flake check
nix build
tests/kvm.sh nixos
~~~

O último comando executa `nix build -L .#vm-test`. O driver do NixOS cria a VM a partir da imagem do Nix store, com escritas descartáveis. Um resultado em cache não comprova nova execução. Use `nix build -L --rebuild .#vm-test` para repetir um teste já construído.

### Agenda e teclado no NixOS

- A4 parcial. Com uma conta fictícia e política informativa, confira a janela de segunda-feira das 08:00 às 20:00 antes e depois do reinício do Noctalia. A primeira sessão usa inglês e a segunda usa pt-BR. O teste exige que o PID do monitor permaneça igual. Não há ensaio de bloqueio.
- A8. O driver consulta a escala de 200% no Sway e envia teclas à VM. F8 abre a agenda, Enter abre os avisos, Tab move o foco para Atualizar e Enter solicita a consulta e retorna à agenda. Esc fecha o painel e F8 reabre com foco em Avisos. A simulação Lua verifica a solicitação de atualização separadamente.
- Confira o log e as capturas `result/en-*.png` e `result/pt-*.png`. O OCR em inglês procura trechos dos avisos e os rótulos de foco na região central de uma tela de 1280 × 800. Confira visualmente os acentos, o fim de cada frase e os dois botões. O ensaio gráfico cobre a agenda informativa e a medição sem confirmação. Ficam fora dele os avisos com cota ou pedido de bloqueio, outras resoluções, fontes personalizadas e leitores de tela.

## Arch Linux x86_64

### Ensaio automático

Baixe a [ISO oficial](https://archlinux.org/download/) e verifique a assinatura. A partir da raiz do checkout, com `blkid` e GNU coreutils no host, execute

~~~sh
tests/kvm.sh arch-auto /caminho/archlinux-x86_64.iso
~~~

O flake fornece QEMU, bsdtar e a mídia NOCTALIA. O Nix usa os arquivos rastreados pelo Git, inclusive `tests/arch-guest.sh`. O lançador extrai o kernel e o initramfs da ISO e inicia o Arch live sem janela com quatro CPUs virtuais. A ISO e a mídia do projeto são somente leitura. Em `result-kvm/`, reserve até 16 GiB para um disco temporário novo a cada execução e 4 GiB para o cache de pacotes `pacman.raw`. Esse arquivo é exclusivo do ensaio. Somente o convidado monta os dois volumes. Descarte o cache com a VM desligada para repetir todos os downloads.

O convidado baixa as dependências pela rede de usuário com os espelhos HTTPS fastly.mirror.pkgbuild.com e geo.mirror.pkgbuild.com. O pacman verifica assinaturas e o roteiro repete a operação uma vez em caso de falha de download. Os pacotes disponíveis variam com a data. Os dois chroots são independentes. O pacstrap usa os mesmos índices e o mesmo cache local em ambos. O ensaio tem duas etapas.

1. `makepkg` como builder, incluindo os testes Lua e Python. Aguarde `NPC_MAKEPKG_PASS`.
2. Instalação do pacote com `pacman -U`, conferência das versões e sessão Sway sem monitor físico para a conta fictícia de UID 1000. O teste verifica o lint e o exemplo instalado, abre o painel e procura Monday com Tesseract. Aguarde `NPC_ARCH_PASS` e saída zero no host.

O pacstrap, o makepkg e a sessão usam espaços de nomes de rede isolados. O disco de trabalho e a captura são descartados ao sair. Registre a versão da ISO, as versões impressas no console e o resultado. O limite de 40 minutos vale para a execução do QEMU. O preparo pelo Nix e a extração do kernel e do initramfs ocorrem antes da contagem. Este ensaio cobre empacotamento e leitura da agenda em uma sessão, sem testar um sistema instalado com login gráfico, reinício do shell ou bloqueio efetivo.

### Preparação manual no host

Baixe e verifique a assinatura da [ISO oficial](https://archlinux.org/download/). Use um diretório novo fora do repositório. O flake fixa o QEMU e o gerador de ISO. A versão do Arch depende da ISO e do estado dos repositórios durante a instalação.

~~~sh
nix build --no-link --print-out-paths .#arch-qemu .#arch-media
base="$HOME/noctalia-arch-test"
tests/kvm.sh arch-install /caminho/archlinux-x86_64.iso "$base"
~~~

O comando recusa diretórios existentes. Ele abre o QEMU com KVM, BIOS, disco virtual de 32 GiB e rede de usuário sem redirecionamento de portas. Para conferir apenas o boot sem janela, prefixe o comando com `HEADLESS=1`. No monitor do QEMU, use `screendump /tmp/arch-boot.ppm` para capturar a tela do convidado e `quit` para sair. Use outro diretório novo para a instalação completa.

### Instalação dentro da VM

Com [archinstall](https://wiki.archlinux.org/title/Archinstall), escolha instalação mínima em /dev/vda, GRUB para BIOS, NetworkManager, idioma en_US.UTF-8 e uma conta fictícia com sudo e UID 1000. Reinicie **dentro da VM** sem fechar o QEMU. O boot pelo CD ocorre só na primeira partida. Na conta de teste, instale as dependências e prepare um chroot limpo para o makepkg antes de desligar.

~~~sh
id -u
sudo pacman -Syu --needed arch-install-scripts python diffutils noctalia sway swaybg foot grim tesseract tesseract-data-eng ttf-dejavu mesa
sudo mkdir /srv/build
sudo pacstrap -K /srv/build base base-devel lua python noctalia
sudo arch-chroot /srv/build useradd -m builder
pacman -Q python && sudo poweroff
~~~

Se o instalador exigir desligar, instale as dependências e prepare o chroot na sessão instalada via chroot do instalador antes de sair. Verifique a disponibilidade do [pacote noctalia](https://archlinux.org/packages/extra/x86_64/noctalia/) e registre dependências ausentes como bloqueios.

### Ensaio iniciado no host

~~~sh
sha256sum "$base/base.qcow2" > "$base/checksum"
tests/kvm.sh arch "$base"
sha256sum -c "$base/checksum"
~~~

A segunda linha abre uma nova sessão sem rede. O script cria uma camada qcow2 temporária sobre a base desligada e a remove ao sair. A terceira linha deve confirmar que a base ficou intacta. Uma ISO somente leitura, com rótulo NOCTALIA, leva apenas os arquivos enumerados em flake.nix. Revise esses arquivos antes do ensaio e use somente dados sintéticos. O Nix considera alterações em arquivos rastreados pelo Git.

### Build e sessão dentro da VM de ensaio

Em um terminal de texto, como UID 1000, copie as fontes para o chroot e construa o pacote como builder. A cópia completa preserva os arquivos locais que o PKGBUILD lê em prepare.

~~~sh
sudo mount -o ro LABEL=NOCTALIA /mnt
sudo cp -r /mnt/. /srv/build/home/builder/project
sudo arch-chroot /srv/build chown -R builder:builder /home/builder/project
sudo arch-chroot /srv/build runuser -u builder -- bash -c 'cd ~/project && chmod -R u+w . && makepkg'
sudo bash -c 'pacman -U /srv/build/home/builder/project/noctalia-parental-controls-*.pkg.tar.zst'
sudo install -Dm644 /usr/share/doc/noctalia-parental-controls/examples/1000.json /etc/noctalia-parental-controls/1000.json
cp -r /mnt/. ~/project
chmod -R u+w ~/project
WLR_RENDERER=pixman LIBGL_ALWAYS_SOFTWARE=1 sway
~~~

No Sway, abra o terminal com Super+Enter e rode o teste sem outra instância do Noctalia.

~~~sh
cd ~/project
tests/arch-session.sh
~~~

O teste deve concluir o lint, confirmar a política de exemplo e encontrar Monday por OCR em tests/schedule.png. Registre versões, saída, resultado esperado e observado antes de desligar a VM. As escritas serão descartadas. Para repetir, use novamente `tests/kvm.sh arch "$base"` no host. Exclua o diretório da base quando terminar os ensaios.

Esses testes não comprovam bloqueio efetivo, isolamento entre duas contas nem acessibilidade a 200%. Consulte a [matriz de aceite](SPECIFICATION.md) para os ensaios restantes.
