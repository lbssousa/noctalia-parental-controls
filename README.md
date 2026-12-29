# Controle parental para Noctalia

O plugin exibe na barra e no painel do Noctalia a agenda semanal definida para a conta atual. A versão experimental 0.2 inclui um [serviço opcional de sistema](docs/SERVICE.md) para aplicar horários e uma cota diária. Ele solicita o bloqueio da sessão gráfica ao logind e depende de um bloqueador compatível no ambiente de trabalho. **Instalar o pacote não ativa bloqueios.** A versão atual não filtra aplicativos nem sites.

A implementação é independente. O [BigLinux](https://github.com/biglinux/big-parental-controls), o GNOME e o Timekpr-nExT são referências de produto. Não é preciso instalar nenhum deles. O projeto adota a [licença MIT](LICENSE), assim como o [Noctalia](https://github.com/noctalia-dev/noctalia/blob/main/LICENSE).

## NixOS

Use o flake local como entrada do seu sistema. No exemplo, o projeto fica em uma subpasta do diretório do flake de configuração.

~~~nix
inputs.parental.url = "path:./noctalia-parental-controls";
~~~

Inclua a entrada parental nos argumentos de outputs. Adicione o módulo abaixo à lista modules de nixosSystem, preservando os módulos existentes.

~~~nix
({ pkgs, ... }: {
  imports = [ parental.nixosModules.default ];
  services.noctalia-parental-controls = {
    enable = true;
    policies."1000" = {
      supervised = true;
      schedule.mon = { start = "08:00"; end = "20:00"; };
    };
  };
})
~~~

Substitua o UID fictício pelo da conta de teste. Neste exemplo só segunda-feira tem horário previsto. Os arquivos gerados pelo Nix são legíveis no Nix store. Não inclua informações privadas.

## Arch Linux

Na raiz do projeto, em ambiente Arch com Noctalia instalado, execute como usuário comum.

~~~sh
makepkg -si
~~~

O administrador pode provisionar uma política para uma conta fictícia de UID 1000 em uma VM limpa.

~~~sh
sudo install -Dm644 examples/1000.json /etc/noctalia-parental-controls/1000.json
~~~

## Ativação no Noctalia

Em **Configurações → Plugins**, adicione uma fonte local do tipo path apontando para o diretório que contém a pasta parental-controls.

| Instalação | Diretório |
|---|---|
| NixOS com módulo | /run/current-system/sw/share/noctalia/plugins |
| Arch Linux | /usr/share/noctalia/plugins |
| Teste com nix build | Caminho absoluto de result/share/noctalia/plugins |

Habilite **Parental Controls** e adicione o widget à barra. O identificador é `lbssousa/parental-controls:status`. Clique para abrir o painel. Se a configuração estiver ausente ou inválida, o plugin informa a falha. Consulte o [contrato da política](docs/COMPATIBILITY.md) para os horários e estados aceitos.

Para abrir o painel pelo teclado, associe o comando abaixo a uma tecla de atalho no compositor.

~~~sh
noctalia msg panel-toggle lbssousa/parental-controls:panel
~~~

No Sway, por exemplo, use `bindsym F8 exec noctalia msg panel-toggle lbssousa/parental-controls:panel` se a tecla estiver livre. Com o painel aberto, **Tab** alterna entre os dois botões. O rótulo **Enter** identifica o botão em foco. Pressione **Enter** para ativá-lo e **Esc** para fechar o painel.

**Avisos** mostra as informações sobre o serviço e a coleta local. **Agenda** volta à semana. **Atualizar** solicita uma nova consulta e volta à agenda.

## Validação local

~~~sh
lua tests/test.lua
python3 -B -m unittest discover -s tests
noctalia plugins lint plugin
nix flake check
nix build
~~~

Consulte o [roteiro KVM](docs/KVM.md) para verificar o host e preparar VMs descartáveis NixOS e Arch Linux.

Para executar o ensaio gráfico de NixOS, use `nix build .#vm-test` em um host com virtualização. Ele inicia uma VM com Sway, Noctalia e o serviço, usa o teclado para navegar no painel de uma conta fictícia e verifica a agenda e os avisos por OCR em inglês e português brasileiro a 200%. A política da VM é apenas informativa.

Em VM Arch descartável, use a instalação e a política de exemplo acima. Em uma sessão Wayland em inglês com suporte a grim, sem outra instância de Noctalia e com Tesseract em inglês, execute `tests/arch-session.sh` como UID 1000. O teste gera uma captura local em tests/schedule.png. Use somente dados sintéticos.

Consulte o [estado dos testes e etapas](docs/STATUS.md) antes de instalar. A [especificação](docs/SPECIFICATION.md) separa o protótipo atual das funções planejadas.

## Desenvolvimento

Leia [CONTRIBUTING.md](CONTRIBUTING.md), [AGENTS.md](AGENTS.md) e o [processo de desenvolvimento e revisão](docs/AI_DEVELOPMENT.md).
