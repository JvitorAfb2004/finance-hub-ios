# FinanceGenius iOS — Design Spec

## Visão Geral

App iOS de gestão financeira pessoal/empresarial, inspirado no Genius Finance (web), construído do zero em SwiftUI com Core Data e arquitetura MVVM. Dados salvos localmente com Core Data — sem backend.

## Stack Tecnológica

| Camada | Tecnologia |
|--------|-----------|
| **Linguagem** | Swift 5.9+ |
| **UI** | SwiftUI (iOS 17+) |
| **Persistência** | Core Data |
| **Arquitetura** | MVVM (Views + @Observable ViewModels + Core Data Models) |
| **Gráficos** | Swift Charts |
| **Navegação** | TabView + NavigationStack |
| **Design System** | Custom (inspirado no Genius Finance web) |

## Módulos Inclusos

1. **Dashboard** — visão geral com métricas, alertas, gráficos
2. **Transações** — CRUD de lançamentos financeiros (entrada/saída)
3. **Calendário Financeiro** — calendário mensal com transações previstas
4. **Fixos Mensais** — despesas/receitas recorrentes
5. **Limites de Gastos** — tetos por categoria com alertas
6. **Metas Financeiras** — objetivos financeiros com progresso
7. **Metas de Vendas** — acompanhamento de metas por canal/vendedor

## Navegação (TabView)

| Aba | Ícone (SF Symbol) | Conteúdo |
|-----|-------------------|----------|
| **Início** | `house` | Dashboard |
| **Transações** | `arrow.left.arrow.right` | Lista de transações + Calendário |
| **Recorrentes** | `repeat` | Fixos Mensais |
| **Planejamento** | `target` | Limites + Metas Financeiras + Metas de Vendas |
| **Ajustes** | `gear` | Configurações |

Cada aba usa `NavigationStack` para navegação interna (drill-down, modais).

## Modelos de Dados (Core Data)

### Transaction
| Atributo | Tipo | Descrição |
|----------|------|-----------|
| id | UUID | Identificador único |
| type | String | `income` ou `expense` |
| title | String | Nome da transação |
| amount | Double | Valor |
| date | Date | Data da transação |
| status | String | `pending` ou `paid` |
| category | String | Nome da categoria |
| isFixed | Bool | Se é transação fixa/recorrente |
| recurrenceId | UUID? | Agrupa transações de mesma recorrência |
| notes | String? | Observações |
| createdAt | Date | Data de criação |

### Category
| Atributo | Tipo | Descrição |
|----------|------|-----------|
| id | UUID | Identificador único |
| name | String | Nome (ex: Alimentação, Transporte) |
| type | String | `income` ou `expense` |
| color | String | Hex da cor |
| order | Int16 | Ordem de exibição |

### SpendingLimit
| Atributo | Tipo | Descrição |
|----------|------|-----------|
| id | UUID | Identificador único |
| name | String | Nome do limite |
| amount | Double | Valor teto |
| category | String? | Categoria associada (nil = global) |
| month | Int16? | Mês específico (1-12) |
| year | Int16? | Ano específico |
| createdAt | Date | Data de criação |

### FinancialGoal
| Atributo | Tipo | Descrição |
|----------|------|-----------|
| id | UUID | Identificador único |
| name | String | Nome da meta |
| targetAmount | Double | Valor alvo |
| currentAmount | Double | Valor atual |
| deadline | Date? | Data limite |
| category | String | `savings`, `investment`, `debtPayoff`, `purchase` |
| color | String | Hex da cor |
| createdAt | Date | Data de criação |

### SalesTarget
| Atributo | Tipo | Descrição |
|----------|------|-----------|
| id | UUID | Identificador único |
| year | Int16 | Ano |
| month | Int16 | Mês (1-12) |
| channel | String? | Canal de venda |
| seller | String? | Vendedor |
| targetAmount | Double | Meta em valor |
| createdAt | Date | Data de criação |

## Estrutura de Pastas

```
FinanceGenius/
├── App/
│   ├── FinanceGeniusApp.swift
│   └── PersistenceController.swift   # Core Data stack
├── Models/                            # Core Data entities (gerados)
│   ├── Transaction+CoreDataProperties.swift
│   ├── Category+CoreDataProperties.swift
│   ├── SpendingLimit+CoreDataProperties.swift
│   ├── FinancialGoal+CoreDataProperties.swift
│   └── SalesTarget+CoreDataProperties.swift
├── ViewModels/
│   ├── DashboardViewModel.swift
│   ├── TransactionViewModel.swift
│   ├── CalendarViewModel.swift
│   ├── FixedMonthlyViewModel.swift
│   ├── SpendingLimitViewModel.swift
│   ├── FinancialGoalViewModel.swift
│   └── SalesTargetViewModel.swift
├── Views/
│   ├── TabBar/
│   │   └── MainTabView.swift
│   ├── Dashboard/
│   │   ├── DashboardView.swift
│   │   ├── MetricCardView.swift
│   │   └── DashboardChartView.swift
│   ├── Transactions/
│   │   ├── TransactionListView.swift
│   │   ├── TransactionModalView.swift
│   │   └── CalendarView.swift
│   ├── FixedMonthly/
│   │   └── FixedMonthlyView.swift
│   ├── Planning/
│   │   ├── PlanningView.swift
│   │   ├── SpendingLimitView.swift
│   │   ├── FinancialGoalView.swift
│   │   └── SalesTargetView.swift
│   ├── Settings/
│   │   └── SettingsView.swift
│   └── Components/
│       ├── AnimatedNumberView.swift
│       ├── EmptyStateView.swift
│       └── ProgressBarView.swift
├── Utilities/
│   ├── Formatters.swift               # Moeda, data
│   └── Colors.swift                   # Design system colors
└── Resources/
    ├── Assets.xcassets/
    └── Preview Content/
```

## Design System

| Token | Valor | Uso |
|-------|-------|-----|
| `primary` | `#3B82F6` | Botões, links, accent |
| `primaryHover` | `#2563EB` | Highlight |
| `primaryLight` | `#EFF6FF` | Background sutil |
| `success` | `#10B981` | Receitas, positivo |
| `danger` | `#EF4444` | Despesas, negativo |
| `warning` | `#F59E0B` | Alertas |
| `bg` | `#F8FAFC` | Fundo geral |
| `surface` | `#FFFFFF` | Cards, listas |
| `border` | `#E2E8F0` | Bordas, separadores |
| `textPrimary` | `#0F172A` | Títulos |
| `textSecondary` | `#475569` | Subtítulos |
| `textMuted` | `#64748B` | Texto auxiliar |

### Tipografia
- Fonte: SF Pro (sistema)
- Pesos: regular (400), medium (500), semibold (600), bold (700)

### Componentes Compartilhados
- `MetricCardView` — card arredondado com ícone, valor, label
- `AnimatedNumberView` — valores que animam ao aparecer
- `ProgressBarView` — barra de progresso horizontal
- `EmptyStateView` — estado vazio com ícone e mensagem
- `TransactionRow` — linha de transação (ícone, título, valor, status)

## Fluxo de Telas

### Dashboard (Início)
- Header: saudação + saldo do mês
- Grid 2×2 de métricas: Receitas, Despesas, Saldo, Lucro Líquido
- Gráfico de barras (Swift Charts) com receitas vs despesas (últimos 6 meses)
- Lista das 5 últimas transações → "Ver mais" navega pra Transações
- Alertas de limites próximos do estouro (se houver)

### Transações
- Segmented Control: **Lista** | **Calendário**
- Lista: search bar, filter por tipo/categoria, listagem agrupada por mês
- Calendário: grid mensal com dots indicando transações no dia; tap no dia mostra lista do dia
- FAB (+) abre modal de nova transação
- Modal: título, valor (teclado numérico), categoria (picker), data, status (pendente/pago)
- Swipe to delete na lista

### Recorrentes (Fixos Mensais)
- Lista de transações com `isFixed = true`
- Cada item: título, valor, próximo vencimento calculado, status
- Badge indicando se está ativo
- FAB (+) pra adicionar novo fixo (mesmo modal de transação com `isFixed = true`)

### Planejamento
- Segmented Control: **Limites** | **Metas Financeiras** | **Metas de Vendas**
- Limites: lista com progresso (ex: "Alimentação R$ 800 / R$ 1.000 — 80%")
- Metas Financeiras: cards com cor, nome, progresso circular, deadline
- Metas de Vendas: lista por mês com channel/seller e progresso

### Ajustes
- Lista estática: preferências de moeda (BRL padrão), notificações (toggle), sobre o app

## Cenários de Erro e Estados

- **Empty state**: cada tela com `EmptyStateView` quando não há dados
- **Loading**: transições suaves com `animation()`, sem splash desnecessário
- **Erro Core Data**: alerta genérico com opção de tentar novamente
- **Validação**: campo valor não pode ser vazio/zero; título obrigatório
- **Confirmação**: swipe to delete com `confirmationDialog`

## Critérios de Sucesso

- App funcional 100% offline (Core Data local)
- Design consistente com o Genius Finance (cores, espaçamentos, cantos)
- 7 módulos implementados conforme descrito
- Dados persistem entre sessões sem perda
- Gráficos funcionais com Swift Charts
