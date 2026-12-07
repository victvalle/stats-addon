# Stats System — Godot 4.7+

Addon reutilizável de atributos baseado em `Resource`, composto por um `StatsComponent` anexado a qualquer `Node` e uma `StatSheet` reutilizável. Buffs/debuffs também são recursos; o estado ativo (duração e stacks) é local a cada componente, portanto compartilhar um mesmo recurso entre entidades não compartilha nem altera seu estado de runtime.

## Instalação

Copie `addons/stats_system` para o projeto consumidor. Ative **Project > Project Settings > Plugins > Stats System** para adicionar o tipo `StatsComponent` ao editor (opcional; também pode criar o nó e anexar o script manualmente). O addon não depende de autoloads ou plugins externos.

## Modelo de composição

- `StatDefinition`: id estável, nome de exibição, valor base e limites.
- `StatSheet`: conjunto de definições e regras de escala reutilizáveis.
- `StatScaling`: transformação `valor * scale + offset`, limitada por min/max.
- `StatModifier`: contribuição flat, percentual aditiva ou multiplicadora.
- `StatEffect`: recurso de buff/debuff com duração, política de empilhamento e modificadores.
- `StatsComponent`: composição por entidade; guarda efeitos ativos e escala local, calcula valores derivados e emite sinais. Suporta avanço automático ou manual de efeitos temporizados.

IDs de atributos e efeitos devem ser únicos em seu contexto. Valores desconhecidos retornam `0.0`.

## Usar em um ator

Adicione um nó `StatsComponent` como filho do ator e atribua-lhe uma `StatSheet` no Inspector. Depois:

```gdscript
@onready var stats: StatsComponent = $StatsComponent

func _ready() -> void:
    print(stats.get_stat(&"health"))
    stats.apply_effect(load("res://data/effects/haste.tres"))
    stats.apply_effect(load("res://data/effects/slow.tres"))
    stats.stat_changed.connect(_on_stat_changed)

func _on_stat_changed(id: StringName, old_value: float, new_value: float) -> void:
    print("%s: %s -> %s" % [id, old_value, new_value])
```

Operações disponíveis: `apply_effect(effect)`, `remove_effect(id)`, `clear_effects()`, `get_active_effect_stacks(id)`, `get_stat(id)`, `set_stat_sheet(sheet)`.

### Atualização manual

Por padrão, efeitos com duração avançam automaticamente em `_process`. Para controlar a simulação externamente, configure `update_mode = StatsComponent.UpdateMode.MANUAL` no Inspector ou por código; o componente desativa o processamento automático. Nesse modo, chame `advance(delta)` uma vez por passo de simulação. A função não retorna valor: no modo manual, um passo válido avança os efeitos; valores negativos ou não finitos e chamadas reentrantes são ignorados. No modo automático, `advance()` emite um aviso e não avança os efeitos. Por exemplo:

```gdscript
stats.update_mode = StatsComponent.UpdateMode.MANUAL
# No seu loop de simulação, exatamente uma vez por componente e passo:
stats.advance(simulation_delta)
```

`advance()` avança as durações dos efeitos temporizados e remove os expirados. Efeitos permanentes não são afetados. Cada passo aceito também emite `advanced(delta)`, tanto no modo automático quanto no manual; sistemas acoplados podem ouvir esse sinal para avançar cooldowns ou execuções próprias sem adicionar um `_process` concorrente:

```gdscript
stats.advanced.connect(cooldown_component.advance)

func _physics_process(delta: float) -> void:
    stats.advance(delta) # MANUAL: um único relógio dirige stats e cooldowns.
```

O addon de stats não possui um sistema de cooldown ou de execução ativo próprio: o sinal é o ponto de integração para esses sistemas externos. Não conecte um listener que também atualize o mesmo relógio em `_process`, pois isso duplicaria o avanço externo.

### Criar uma definição

Crie `StatDefinition` (`Resource > New Resource...`) para cada atributo, atribua um ID como `health` ou `move_speed`, valor base e limites; inclua as definições em um `StatSheet`. Recursos em `addons/stats_system/examples/` demonstram o formato `.tres`.

### Criar buffs e debuffs

Crie `StatModifier` para cada contribuição e configure `stat_id`, operação e valor. `ADDITIVE_PERCENT` usa fração (`0.15` = +15%, `-0.25` = -25%); `MULTIPLIER` usa um fator direto (`1.25` = ×1,25; `0.8` = ×0,8). Agrupe os modificadores em `StatEffect`. `duration <= 0` significa permanente até remoção. Políticas:

- `REFRESH`: reseta duração e mantém um stack;
- `ADD_STACK`: adiciona stack até `max_stacks` e renova a duração;
- `IGNORE`: não altera um efeito já ativo com o mesmo ID.

## Escala sem sistema de nível

A escala não assume nível ou curva de XP. Uma regra em `StatSheet.scaling` escala um atributo de todas as entidades que usam aquela sheet. Para variar uma instância — por dificuldade, tamanho, classe ou balanceamento — use `component.set_stat_scale(&"health", 1.25, 20.0)`, que produz `valor_escalado * 1.25 + 20`. Remova o ajuste local com `clear_stat_scale(id)`. Ambas as formas deixam as definições e sheets compartilhadas intactas. Efeitos aplicam-se após a escala. Limites da definição são aplicados ao resultado final.

## Ordem do cálculo

1. Valor base.
2. Escala da sheet (`base * scale + offset`, clamp opcional).
3. Escala local do componente (`valor * scale + offset`).
4. Modificadores de efeitos: `(valor + soma_flat) * (1 + soma_percentuais) * produto(fatores_multiplicadores)`; stacks repetem a contribuição.
5. Clamp mínimo/máximo do `StatDefinition`.

## Sinais

`stat_changed(stat_id, old_value, new_value)`, `effect_applied(effect_id, stacks)`, `effect_removed(effect_id)` e `effect_stack_changed(effect_id, stacks)`. Os sinais de atributos são emitidos no primeiro cálculo e quando o valor derivado muda.

## Testes e demonstração

Execute `tests/run_tests.gd` em modo headless com Godot. `examples/effect_demo.gd` ilustra a composição e a escala em um ator com filho `StatsComponent` usando a sheet e os efeitos exemplo.
