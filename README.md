# ⚔️ Masmorra D10

Aplicativo em **Flutter / Dart** para gerenciamento de exploração de masmorras, iniciativa, moral, pontos de vida, condições e tempo de jogo em RPGs de mesa no estilo **Old-School / AD&D 2ª Edição** (`1d10 + Velocidade da Arma / Custo de Ação`), com interface Dark Fantasy em **Português (BR)** e **Inglês (EN)**.

---

## 📑 Índice

1. [Visão Geral e Guias](#-visão-geral-e-guias)
2. [Contador de Tempo Total](#-contador-de-tempo-total)
3. [Guia de Combate](#-guia-de-combate)
4. [Guia de Exploração](#-guia-de-exploração)
5. [Pontos de Vida, Inconsciência e Morte](#-pontos-de-vida-inconsciência-e-morte)
6. [Modo Seguro para Compartilhamento de Tela](#-modo-seguro-para-compartilhamento-de-tela)
7. [Condições e Avisos de Expiração](#-condições-e-avisos-de-expiração)
8. [Presets (Grupos e Encontros)](#-presets-grupos-e-encontros)
9. [Configurações Disponíveis](#-configurações-disponíveis)
10. [Atalhos de Teclado](#-atalhos-de-teclado)
11. [Execução no Windows Desktop e Desenvolvimento](#-execução-no-windows-desktop-e-desenvolvimento)
12. [Estrutura do Código-Fonte](#-estrutura-do-código-fonte)

---

## 🧭 Visão Geral e Guias

A tela principal (`CombatScreen`) é dividida em duas guias sincronizadas que compartilham os personagens do grupo e o relógio de tempo total:

- **🛡️ Combate**: Controle de iniciativa, rodadas, turnos, moral dos monstros, dano/cura e condições.
- **🧭 Exploração**: Acompanhamento da equipe organizada pela **Ordem de Marcha**, avançando em **Turnos de Exploração**, com notas persistentes da masmorra e notas individuais dos PJs.

---

## ⏳ Contador de Tempo Total

No topo das duas guias, uma barra fixa exibe o **Tempo Total** acumulado da sessão (persistido automaticamente e com botão para zerar):

- **Padrão**: `1 Turno de Exploração = 10 min` e `1 Rodada de Combate = 1 min`.
- As durações da rodada de combate e do turno de exploração podem ser ajustadas em **Configurações** (em **Segundos** ou **Minutos**).
- Quando a duração é menor que 1 minuto ou possui fração, o contador exibe segundos e minutos combinados (ex.: `6 seg`, `1 min 30 seg`, `1h 05min (65 min)`).
- Voltar uma rodada ou um turno de exploração também desfaz o tempo correspondente.

---

## 🛡️ Guia de Combate

### 🎲 Iniciativa (`Dado + Velocidade / Ação`)
- **Fórmula**: `Iniciativa Total = Rolagem do Dado + Velocidade da Arma / Custo de Ação`.
- **Dado configurável**: `d4`, `d6`, `d8`, `d10` (padrão), `d12`, `d20` ou `d100`.
- **Ordenação**:
  - **Menor valor primeiro** (padrão AD&D) ou **Maior valor primeiro**.
  - **Desempate**: maior **Destreza** primeiro e, em seguida, ordem alfabética (ou **Ordem de Marcha** antes de a iniciativa ser rolada).
- **Rolagem e entrada manual**:
  - Use **Rolar Iniciativa** para rolar para toda a mesa de uma vez.
  - Clique no bloco de iniciativa do card ou no ícone de edição (`Icons.edit_note`) para digitar o resultado obtido em dados físicos.
  - Também é possível ordenar manualmente pela **Ordem de Marcha** clicando no ícone de caminhada (`Icons.directions_walk`) na barra de informações.

### 🔄 Contagem de Rodadas e Turnos
- O botão **Próximo Combatente** avança a vez ativa na lista.
- **Rodada**: só é incrementada ao final da passagem de todos os combatentes da lista.
- **Turno de Combate**: avança automaticamente a cada **10 rodadas** por padrão (configurável em **Rodadas por Turno**).
- O botão **Anterior** retrocede a vez ativa, revertendo rodada, turno, tempo total e condições quando cruza a virada da lista.

### 🚩 Teste de Moral dos Monstros
- Monstros podem receber um valor numérico de **Moral** na criação ou edição (e ao salvar/carregar encontros).
- O botão **Rolar Moral** rola os dados configurados (padrão `2d10`, configurável em quantidade de dados e faces em Configurações) para todos os monstros vivos que possuem Moral definida.
- Se `rolagem ≤ Moral`: o monstro passa no teste.
- Se `rolagem > Moral`: o monstro recebe automaticamente a condição **Fugindo** (`∞`).
- Um diálogo resume o resultado da rolagem de cada criatura.

---

## 🧭 Guia de Exploração

- **Ordem de Marcha**: campo exclusivo para **PJs** (`Ordem de Marcha`, ex.: `1`, `2`, `3` ou texto descritivo). Na guia Exploração, o grupo é mantido automaticamente ordenado por esse campo (ordem numérica inicial seguida de ordem alfabética).
- **Bloqueio de Monstros**: na guia Exploração não é possível adicionar combatentes da facção **Monstro** nem carregar presets do tipo **Encontro** (apenas **Grupos** de PJs/PdMs são exibidos).
- **Turno de Exploração**: ao avançar todos os personagens da lista de exploração, o **Turno de Exploração** aumenta em `+1` e soma a duração configurada (padrão `10 min`) ao **Tempo Total**.
- **Notas de Exploração e Notas dos PJs**:
  - Painel recolhível **Notas de Exploração** no topo da lista (salvo automaticamente em `SharedPreferences`) para registrar salas, armadilhas, pistas e recursos.
  - Campo **Notas** individual para cada **PJ** nos diálogos de criação/edição, exibido diretamente no card durante a exploração.

---

## ❤️ Pontos de Vida, Inconsciência e Morte

### 🧪 Fórmulas de Dados e Dano/Cura Total
- O campo **PV Máximo** aceita números inteiros (`18`) ou expressões de dados (`2d8+4`, `3d6`, `1d10-1`), validadas por `HpDiceParser`.
- Em cada card estão disponíveis os botões rápidos **`-1` / `+1`** e o diálogo **Dano / Cura** (`HpChangeDialog`) para digitar o valor total e visualizar o resultado antes de aplicar.

### 💀 Regras de Morte e Inconsciência Configuráveis
Em **Configurações**, você escolhe os detalhes de combate:

1. **Limite de Morte (Personagens — PJ/PdM)**:
   - **`-10 PV` (padrão)**: ao cair para `0 PV` ou menos (até `-9`), o personagem recebe automaticamente a condição **`Inconsciente`**. Ao final de cada rodada completa de combate, personagens inconscientes perdem **`-1 PV`**. Quando atingem **`-10 PV`**, morrem. Curar acima de `0 PV` remove a condição `Inconsciente`.
   - **`0 PV`**: personagens morrem imediatamente ao atingir `0 PV`.
2. **Comportamento ao Morrer (Monstros e Personagens independentemente)**:
   - **Marcar `Morto (∞)` (padrão)**: mantém o combatente na lista marcado com a condição `Morto` (e exibe janela de aviso).
   - **Remover da lista**: remove automaticamente o combatente da mesa e exibe janela informando a morte.

---

## 👁️ Modo Seguro para Compartilhamento de Tela

- Ativado pelo ícone de olho na barra superior (`👁️` / `👁️‍🗨️`) ou em **Configurações > Ocultar PV dos Monstros**.
- Para combatentes da facção **Monstro**:
  - O card substitui os valores numéricos e a barra de progresso por **`PV: Oculto`**.
  - O diálogo **Dano / Cura** também oculta os valores atuais, a barra de PV e o cálculo de PV resultante na pré-visualização (exibindo apenas `Dano: -X` e `Cura: +X`), permitindo que o Mestre aplique dano com a tela compartilhada sem revelar a vida das criaturas.

---

## ⚡ Condições e Avisos de Expiração

- Adicione efeitos temporários pelo menu (`⋮`) do card com nome, duração e tipo de decremento:
  - **Por Turno (`t`)**: decrementa quando o Turno de Combate avança (a cada N rodadas) ou a cada Turno de Exploração.
  - **Por Rodada (`r`)**: decrementa ao final de cada rodada completa de combate; na Exploração, decrementa proporcionalmente à equivalência de rodadas de 1 turno de exploração (ex.: `10` rodadas por padrão).
- **Janela de Aviso**: sempre que um ou mais efeitos chegam ao fim, uma janela (`Efeito Encerrado`) é exibida informando qual condição terminou e em qual combatente.

---

## 📂 Presets (Grupos e Encontros)

Acesse pelo ícone de marcador (`Icons.bookmark`) na barra superior (`PresetsScreen`):

- **Grupos (PJs)** e **Encontros (Monstros/PdMs)** salvos localmente de forma persistente via `SharedPreferences`.
- **Salvar da Mesa**: salva rapidamente os PJs atuais como Grupo ou os Monstros/PdMs atuais como Encontro.
- **Atualizar Preset Existente (`Icons.sync`)**: sobrescreve um preset salvo com os combatentes ativos na mesa principal, preservando os **PVs atuais**, `Ordem de Marcha`, `Moral`, `Notas` e a fórmula original de dados (`hpExpression`).
- **Rolagem Automática de Vida em Encontros**: ao carregar um **Encontro**, todas as criaturas com fórmula em `hpExpression` (ou padrão `NdM+X` nas notas) têm seus pontos de vida rolados novamente de forma independente.
- **Detecção de Duplicatas**: permite cancelar, adicionar apenas novos ou adicionar todos.

---

## ⚙️ Configurações Disponíveis

No menu **Configurações** (`Icons.settings`), tudo é persistido automaticamente:

- **Ordem da Iniciativa**: Menor valor primeiro / Maior valor primeiro.
- **Dado de Iniciativa**: `d4`, `d6`, `d8`, `d10`, `d12`, `d20`, `d100`.
- **Rolar Dado Automático**: ativa/desativa a rolagem automática de iniciativa ao adicionar novos combatentes.
- **Dados de Moral**: quantidade de dados (1 a 20) e faces (`d4` a `d100`; padrão `2d10`).
- **Rodadas por Turno**: número de rodadas para avançar 1 Turno de Combate (padrão `10`).
- **Duração de 1 Rodada**: valor numérico + unidade (`Seg` ou `Min`; padrão `1 min`), exibindo a duração total calculada de 1 Turno de Combate.
- **Duração de 1 Turno de Exploração**: valor numérico + unidade (`Seg` ou `Min`; padrão `10 min`).
- **Limite de Morte (Personagens)**: `0 PV` ou `-10 PV`.
- **Monstros ao Morrer / Personagens ao Morrer**: `Remover da lista` ou `Marcar Morto (∞)`.
- **Ocultar PV dos Monstros**: alterna o modo privado para compartilhamento de tela.

---

## ⌨️ Atalhos de Teclado

Disponíveis na tela principal (Desktop / Web):

| Tecla | Ação |
| :--- | :--- |
| `Espaço` | Avança para o próximo combatente (na guia **Combate** ou **Exploração**) |
| `Seta Esquerda` ou `Backspace` | Volta para o combatente anterior (na guia ativa) |
| `R` | Rola iniciativa de todos os combatentes (somente na guia **Combate**) |
| `N` | Abre o diálogo de **Novo Combatente** (respeitando o bloqueio de monstros na Exploração) |

---

## 🖥️ Execução no Windows Desktop e Desenvolvimento

### Pacote Portátil Windows
O pacote pronto para distribuição fica em `dist/MasmorraD10_Desktop/` (e compactado em `dist/MasmorraD10_Desktop.zip`):
1. Extraia a pasta completa mantendo **`MasmorraD10.exe`** e a pasta **`web/`** juntos no mesmo diretório.
2. Execute **`MasmorraD10.exe`** (ou `iniciar_desktop.bat`). O launcher local (`desktop/launcher.dart`) inicia um servidor HTTP loopback local (portas `28482`–`28490`) e abre o aplicativo em janela dedicada no Microsoft Edge (ou navegador padrão).

### Comandos de Desenvolvimento (Flutter)

```powershell
# Instalar dependências
flutter pub get

# Análise estática
flutter analyze --no-pub

# Executar suíte de testes automatizados
flutter test --no-pub

# Compilar versão Web (base do pacote Desktop)
flutter build web --no-pub

# Recompilar o executável launcher Windows (se modificar desktop/launcher.dart)
dart compile exe desktop/launcher.dart -o MasmorraD10.exe
```

---

## 📁 Estrutura do Código-Fonte

```text
Masmorras D10/
├── desktop/
│   └── launcher.dart                       # Launcher HTTP + janela Desktop para Windows
├── dist/
│   ├── MasmorraD10_Desktop/                # Pacote portátil (MasmorraD10.exe + web/)
│   └── MasmorraD10_Desktop.zip             # Arquivo compactado para distribuição
├── lib/
│   ├── main.dart                           # Entrada da aplicação e configuração de tema/l10n
│   ├── controllers/
│   │   ├── encounter_manager.dart          # Persistência, atualização e rolagem de Presets
│   │   └── locale_controller.dart          # Controle de idioma em tempo real (PT/EN)
│   ├── l10n/
│   │   └── app_localizations.dart          # Traduções PT-BR e EN
│   ├── models/
│   │   ├── combatant.dart                  # Modelo de combatente, PV, Moral e Ordem de Marcha
│   │   ├── condition.dart                  # Condições, tipos de decremento e avisos
│   │   ├── dice_type.dart                  # Tipos de dados (d4 a d100)
│   │   ├── encounter_preset.dart           # Modelo de Grupos e Encontros
│   │   ├── faction.dart                    # Facções (PJ, PdM, Monstro) e cores
│   │   └── sort_order.dart                 # Ordem crescente/decrescente de iniciativa
│   ├── providers/
│   │   └── combat_provider.dart            # Regras centrais de iniciativa, tempo, moral e morte
│   ├── theme/
│   │   └── app_theme.dart                  # Tema Dark Fantasy (dourado e ardósia)
│   ├── utils/
│   │   └── hp_dice_parser.dart             # Parser e rolador de fórmulas de PV (ex: 2d8+4)
│   ├── views/
│   │   ├── combat_screen.dart              # Tela principal com guias Combate e Exploração
│   │   ├── presets_screen.dart             # Tela de gerenciamento e atualização de Presets
│   │   └── settings_dialog.dart            # Diálogo completo de Configurações
│   └── widgets/
│       ├── combatant_card.dart             # Card do combatente (Combate e Exploração)
│       ├── language_selector.dart          # Seletor de idioma na AppBar
│       └── dialogs/
│           ├── add_combatant_dialog.dart   # Criação individual ou em lote
│           ├── conditions_dialog.dart      # Adição de condições/efeitos temporários
│           ├── edit_combatant_dialog.dart  # Edição completa de combatente e notas
│           ├── encounter_dialog.dart       # Seletor rápido de Presets
│           └── hp_change_dialog.dart       # Dano/Cura total (com modo PV Oculto)
└── test/                                   # Suíte de testes unitários e de widget (50 testes)
```
