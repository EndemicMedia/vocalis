# V5-T04 / V5-T08 seed content (data only)

Status: partial work ahead of the open V4 gate. Neither ticket is complete.

## Delivered

- `VocalisPersistence/SeedData/UrgentSeedCatalog.swift`: 10 urgent phrases per language.
- `VocalisPersistence/SeedData/EverydaySeedCatalog.swift`: 10 everyday phrases per language.
- `V5SeedContentTests.swift`: pairing, unique IDs and texts, validation, review marker.

Neither catalog is installed or shown yet; `SeedCatalog.current` is unchanged.

## Open

- `UrgentPhraseProvider` (needs the V5-T01 contract), TTS path and UI.
- Locale-aware seed loading, pt-BR voice check, history search and tags.

## H3 review sheet: pt-BR `needs-native-review`

Check naturalness, register and gender neutrality. Also check the existing
starter phrase "Muito obrigado pela ajuda.", which uses the masculine form.

### Urgent

| Intent | English | pt-BR | Reviewer note |
|---|---|---|---|
| Help | I need help now. | Preciso de ajuda agora. | |
| Pain | I am in pain. | Estou com dor. | |
| Breathing | I cannot breathe well. | Não consigo respirar bem. | |
| Feeling unwell | I feel very unwell. | Estou passando muito mal. | |
| Emergency call | Please call emergency services. | Por favor, ligue para a emergência. | |
| Contacting someone | Please call my family. | Por favor, ligue para a minha família. | |
| Stopping | Please stop. | Pare, por favor. | |
| Staying | Please stay with me. | Por favor, fique comigo. | |
| Restroom | I need the restroom now. | Preciso ir ao banheiro agora. | |
| Communication | I cannot speak. Please wait while I type. | Não consigo falar. Espere enquanto eu digito, por favor. | |

### Everyday

| Intent | English | pt-BR | Reviewer note |
|---|---|---|---|
| Yes | Yes, please. | Sim, por favor. | |
| No | No, thank you. | Não, agradeço. | |
| Not understood | I did not understand. | Não entendi. | |
| Still typing | Please wait, I am still typing. | Espere, ainda estou digitando. | |
| Hunger | I am hungry. | Estou com fome. | |
| Thirst | I am thirsty. | Estou com sede. | |
| Temperature | I am cold. | Estou com frio. | |
| Rest | I want to rest. | Quero descansar. | |
| Going home | I want to go home. | Quero ir para casa. | |
| Farewell | See you later. | Até mais tarde. | |
