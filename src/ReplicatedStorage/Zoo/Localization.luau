-- Localization: todo texto de interface passa por aqui (CLAUDE.md, regra 7).
-- Inglês (en) é o padrão e também a chave: Get("Sold out") devolve a tradução do idioma atual,
-- ou o próprio texto em inglês se ainda não houver tradução. Textos com valores usam a frase com
-- %d / %s como chave: string.format(L.Get("Fed! (-%d)"), 10).
-- Mensagens que vêm do servidor (em inglês) são traduzidas por padrões em Message().

local Localization = {}
Localization.DEFAULT = "en"
Localization.LANGUAGES = { "en", "pt", "es" }
Localization.NAMES = { en = "English", pt = "Português", es = "Español" }

local current = Localization.DEFAULT
local changed = Instance.new("BindableEvent")
Localization.Changed = changed.Event

-- [inglês] = { pt, es }
local S = {
	-- HUD
	["New Animals In:"] = { "Novos animais em:", "Nuevos animales en:" },
	["RESCUE"] = { "RESGATE", "RESCATE" },
	["MY ZOO"] = { "MEU ZOO", "MI ZOO" },
	["ANIMALS"] = { "ANIMAIS", "ANIMALES" },
	["Stats"] = { "Status", "Datos" },
	["Settings"] = { "Ajustes", "Ajustes" },
	["Habitat"] = { "Habitat", "Hábitat" },
	["Paths"] = { "Caminhos", "Caminos" },
	["Decor"] = { "Decoração", "Decoración" },
	["Remove"] = { "Remover", "Quitar" },
	["Build a habitat and adopt animals!"] = { "Construa um habitat e adote animais!", "¡Construye un hábitat y adopta animales!" },
	["  %d%% happy  ·  +%s💰/s"] = { "  %d%% felizes  ·  +%s💰/s", "  %d%% felices  ·  +%s💰/s" },
	["Connection problem, try again"] = { "Problema de conexão, tente de novo", "Problema de conexión, inténtalo de nuevo" },
	["New animals arrived at the Animal Rescue!"] = { "Novos animais chegaram ao Resgate!", "¡Llegaron nuevos animales al Rescate!" },
	-- Resgate
	["🐾 Animal Rescue"] = { "🐾 Resgate de Animais", "🐾 Rescate de Animales" },
	["<b>%d</b> waiting for a home"] = { "<b>%d</b> esperando um lar", "<b>%d</b> esperando un hogar" },
	["All adopted!"] = { "Todos adotados!", "¡Todos adoptados!" },
	["Sold out"] = { "Esgotado", "Agotado" },
	["%s cells each"] = { "%s células cada", "%s celdas cada uno" },
	["💰 <b>+%s/s</b> when happy"] = { "💰 <b>+%s/s</b> quando feliz", "💰 <b>+%s/s</b> si está feliz" },
	["🔮 Coming next: %s"] = { "🔮 A seguir: %s", "🔮 Próximamente: %s" },
	["Animals waiting for a new home. New arrivals in <b>%s</b>."] = { "Animais esperando um novo lar. Novos chegam em <b>%s</b>.", "Animales esperando un nuevo hogar. Llegan nuevos en <b>%s</b>." },
	["You adopted a %s! Put it in a habitat."] = { "Você adotou: %s! Coloque-o em um habitat.", "¡Adoptaste: %s! Ponlo en un hábitat." },
	["✨ %s %s at the Animal Rescue! ✨"] = { "✨ %s %s no Resgate! ✨", "✨ ¡%s %s en el Rescate! ✨" },
	["Only 1 available · earns x%s 💰 · follow the beam of light!"] = { "Só 1 disponível · rende x%s 💰 · siga o feixe de luz!", "Solo 1 disponible · gana x%s 💰 · ¡sigue el rayo de luz!" },
	-- Inventário
	["📦 My Animals"] = { "📦 Meus Animais", "📦 Mis Animales" },
	["👉 To place an animal, click one of your habitats and press <b>Add</b>."] = { "👉 Para colocar um animal, clique em um dos seus habitats e aperte <b>Adicionar</b>.", "👉 Para colocar un animal, haz clic en uno de tus hábitats y pulsa <b>Añadir</b>." },
	["You have no animals waiting. Adopt some at the Animal Rescue!"] = { "Você não tem animais esperando. Adote alguns no Resgate!", "No tienes animales esperando. ¡Adopta algunos en el Rescate!" },
	["Go to Rescue"] = { "Ir ao Resgate", "Ir al Rescate" },
	-- Estatísticas
	["⭐ My Zoo"] = { "⭐ Meu Zoo", "⭐ Mi Zoo" },
	["Zoo rating  %s"] = { "Avaliação do zoo  %s", "Valoración del zoo  %s" },
	["😊 Average happiness: <b>%d%%</b>"] = { "😊 Felicidade média: <b>%d%%</b>", "😊 Felicidad media: <b>%d%%</b>" },
	["🐾 Animals: <b>%d</b>   🏞️ Habitats: <b>%d</b>   🌳 Decorations: <b>%d</b>"] = { "🐾 Animais: <b>%d</b>   🏞️ Habitats: <b>%d</b>   🌳 Decorações: <b>%d</b>", "🐾 Animales: <b>%d</b>   🏞️ Hábitats: <b>%d</b>   🌳 Decoraciones: <b>%d</b>" },
	["💰 Animal income: <b>+%s/s</b>. Each animal earns by species, rarity and mutation, times how happy it is."] = { "💰 Renda dos animais: <b>+%s/s</b>. Cada animal rende conforme espécie, raridade e mutação, vezes a felicidade dele.", "💰 Ingresos de animales: <b>+%s/s</b>. Cada animal gana según especie, rareza y mutación, por lo feliz que esté." },
	["💰 Income"] = { "💰 Renda", "💰 Ingresos" },
	["Your animals earn coins on their own, every second. Happier, rarer and mutated animals earn more."] = { "Seus animais rendem moedas sozinhos, a cada segundo. Animais mais felizes, raros e com mutação rendem mais.", "Tus animales ganan monedas solos, cada segundo. Los más felices, raros y con mutación ganan más." },
	["✨ Zoo appeal: <b>%d</b> → <b>+%d%%</b> income. Decorations <b>outside</b> habitats (benches, flowers, fountains...) add %d%% each appeal point, up to +%d%%."] = { "✨ Atratividade: <b>%d</b> → <b>+%d%%</b> de renda. Decorações <b>fora</b> dos habitats (bancos, flores, fontes...) somam %d%% por ponto, até +%d%%.", "✨ Atractivo: <b>%d</b> → <b>+%d%%</b> de ingresos. Las decoraciones <b>fuera</b> de los hábitats (bancos, flores, fuentes...) suman %d%% por punto, hasta +%d%%." },
	["⚠️ Saving is off on this server (the game needs to be published)."] = { "⚠️ O salvamento está desligado neste servidor (o jogo precisa ser publicado).", "⚠️ El guardado está desactivado en este servidor (el juego debe publicarse)." },
	-- Guia
	["📖 How to Play"] = { "📖 Como Jogar", "📖 Cómo Jugar" },
	["📖 Game Guide"] = { "📖 Guia do Jogo", "📖 Guía del Juego" },
	["← Back"] = { "← Voltar", "← Volver" },
	["🏞️ <b>Build habitats:</b> press <b>1</b> (or the Habitat slot), pick a type and drag on your land. Any size from 3x3 to 12x12."] = { "🏞️ <b>Construa habitats:</b> aperte <b>1</b> (ou o espaço Habitat), escolha um tipo e arraste no seu terreno. Qualquer tamanho de 3x3 a 12x12.", "🏞️ <b>Construye hábitats:</b> pulsa <b>1</b> (o la casilla Hábitat), elige un tipo y arrastra en tu terreno. Cualquier tamaño de 3x3 a 12x12." },
	["🐾 <b>Adopt animals</b> at the Animal Rescue. New animals arrive every 5 minutes, and you can always see who is coming next."] = { "🐾 <b>Adote animais</b> no Resgate. Novos animais chegam a cada 5 minutos, e você sempre vê quem vem a seguir.", "🐾 <b>Adopta animales</b> en el Rescate. Llegan animales nuevos cada 5 minutos y siempre puedes ver quién viene después." },
	["💎 <b>Rarity and mutations:</b> rescued animals can be Common, Rare, Epic, Legendary or Mythic, and Giant, Golden, Frost or Rainbow. They earn more 💰 per second, but only when they are happy. A beam of light over the Rescue means a Legendary or Mythic animal is waiting!"] = { "💎 <b>Raridade e mutações:</b> os animais podem ser Comum, Raro, Épico, Lendário ou Mítico, e Gigante, de Ouro, de Gelo ou Arco-íris. Eles rendem mais 💰 por segundo, mas só quando estão felizes. Um feixe de luz sobre o Resgate quer dizer que há um animal Lendário ou Mítico esperando!", "💎 <b>Rareza y mutaciones:</b> los animales pueden ser Común, Raro, Épico, Legendario o Mítico, y Gigante, de Oro, de Hielo o Arcoíris. Ganan más 💰 por segundo, pero solo si están felices. ¡Un rayo de luz sobre el Rescate significa que espera un animal Legendario o Mítico!" },
	["➕ <b>Click a habitat</b> to add animals, feed them and see exactly why they are happy or not."] = { "➕ <b>Clique em um habitat</b> para adicionar animais, alimentá-los e ver exatamente por que estão felizes ou não.", "➕ <b>Haz clic en un hábitat</b> para añadir animales, alimentarlos y ver exactamente por qué están felices o no." },
	["🌳 <b>Decorate:</b> rocks, trees, ponds and toys <b>inside</b> a habitat of the right type keep the animals entertained. Benches, flowers and fountains <b>outside</b> boost the income of all your animals."] = { "🌳 <b>Decore:</b> pedras, árvores, lagos e brinquedos <b>dentro</b> de um habitat do tipo certo divertem os animais. Bancos, flores e fontes <b>fora</b> aumentam a renda de todos os seus animais.", "🌳 <b>Decora:</b> rocas, árboles, estanques y juguetes <b>dentro</b> de un hábitat del tipo correcto entretienen a los animales. Bancos, flores y fuentes <b>fuera</b> aumentan los ingresos de todos tus animales." },
	["🛤️ <b>Paths</b> (key 2) let you design walkways. Key <b>4</b> removes decorations (half the price back)."] = { "🛤️ <b>Caminhos</b> (tecla 2) desenham as passarelas. A tecla <b>4</b> remove decorações (devolve metade do preço).", "🛤️ <b>Caminos</b> (tecla 2) dibujan los senderos. La tecla <b>4</b> quita decoraciones (devuelve la mitad del precio)." },
	["⏸️ <b>No rush:</b> while you are offline, nobody gets hungry, and your zoo keeps earning at half speed (up to 6 hours)."] = { "⏸️ <b>Sem pressa:</b> enquanto você está offline, ninguém passa fome, e o zoo continua rendendo pela metade (até 6 horas).", "⏸️ <b>Sin prisa:</b> mientras no estás, nadie pasa hambre y tu zoo sigue ganando a mitad de velocidad (hasta 6 horas)." },
	-- Painel do recinto
	["%s %d%% happy"] = { "%s %d%% felizes", "%s %d%% felices" },
	["No animals here yet"] = { "Ainda não há animais aqui", "Aún no hay animales aquí" },
	["🍖 Food"] = { "🍖 Comida", "🍖 Comida" },
	["Feed"] = { "Alimentar", "Alimentar" },
	["Feed 💰%d"] = { "Alimentar 💰%d", "Alimentar 💰%d" },
	["🧑‍🌾 Keeper hired"] = { "🧑‍🌾 Tratador contratado", "🧑‍🌾 Cuidador contratado" },
	["Keeper 💰%d"] = { "Tratador 💰%d", "Cuidador 💰%d" },
	["📐 Space"] = { "📐 Espaço", "📐 Espacio" },
	["🎾 Fun"] = { "🎾 Diversão", "🎾 Diversión" },
	["%d items"] = { "%d itens", "%d objetos" },
	["In this habitat"] = { "Neste habitat", "En este hábitat" },
	["Take out"] = { "Retirar", "Sacar" },
	["Add animals"] = { "Adicionar animais", "Añadir animales" },
	["Add"] = { "Adicionar", "Añadir" },
	["No animals in your inventory. Adopt some at the Animal Rescue!"] = { "Nenhum animal no inventário. Adote alguns no Resgate!", "No hay animales en tu inventario. ¡Adopta algunos en el Rescate!" },
	["Demolish habitat"] = { "Demolir habitat", "Demoler hábitat" },
	["Click again to confirm"] = { "Clique de novo para confirmar", "Haz clic otra vez para confirmar" },
	["Neighbors: <b>%d</b>"] = { "Vizinhos: <b>%d</b>", "Vecinos: <b>%d</b>" },
	["Space"] = { "Espaço", "Espacio" },
	["Group"] = { "Grupo", "Grupo" },
	["Food"] = { "Comida", "Comida" },
	["Fun"] = { "Diversão", "Diversión" },
	["Neighbors"] = { "Vizinhos", "Vecinos" },
	-- Construção
	["Not enough coins"] = { "Moedas insuficientes", "Monedas insuficientes" },
	["Drag to draw"] = { "Arraste para desenhar", "Arrastra para dibujar" },
	["🎾 Fun for the animals!"] = { "🎾 Diversão para os animais!", "🎾 ¡Diversión para los animales!" },
	["Wrong habitat type: no fun"] = { "Habitat errado: sem diversão", "Hábitat equivocado: sin diversión" },
	["✨ +%d appeal"] = { "✨ +%d de atratividade", "✨ +%d de atractivo" },
	["<b>Habitat:</b> choose a type, then click and drag on your land (3x3 to 12x12). Each animal needs room, so bigger is happier!"] = { "<b>Habitat:</b> escolha um tipo, depois clique e arraste no terreno (3x3 a 12x12). Cada animal precisa de espaço, então maior é mais feliz!", "<b>Hábitat:</b> elige un tipo y luego haz clic y arrastra en tu terreno (3x3 a 12x12). Cada animal necesita espacio, ¡más grande es más feliz!" },
	["Cost: 💰%d + 💰%d per cell  ·  Right click or Q to cancel"] = { "Custo: 💰%d + 💰%d por célula  ·  Botão direito ou Q para cancelar", "Coste: 💰%d + 💰%d por celda  ·  Clic derecho o Q para cancelar" },
	["<b>Paths:</b> click and drag to paint walkways for your visitors."] = { "<b>Caminhos:</b> clique e arraste para pintar passarelas no seu zoo.", "<b>Caminos:</b> haz clic y arrastra para pintar senderos en tu zoo." },
	["🐾 For animals"] = { "🐾 Para animais", "🐾 Para animales" },
	["🌸 Nature"] = { "🌸 Natureza", "🌸 Naturaleza" },
	["🎡 For visitors"] = { "🎡 Enfeites", "🎡 Adornos" },
	["Fun for any animal when placed inside a habitat."] = { "Diverte qualquer animal quando fica dentro de um habitat.", "Divierte a cualquier animal dentro de un hábitat." },
	["Fun for %s animals when placed inside a %s habitat."] = { "Diverte animais de %s quando fica dentro de um habitat de %s.", "Divierte a animales de %s dentro de un hábitat de %s." },
	["Place it outside habitats to make your zoo more attractive."] = { "Coloque fora dos habitats para deixar o zoo mais atraente.", "Colócalo fuera de los hábitats para que tu zoo sea más atractivo." },
	["<b>%s</b>: %s  ·  R to rotate"] = { "<b>%s</b>: %s  ·  R para girar", "<b>%s</b>: %s  ·  R para girar" },
	["<b>Remove:</b> click a decoration or path to remove it. You get half the price back. (To remove a habitat, click it without a tool.)"] = { "<b>Remover:</b> clique em uma decoração ou caminho para remover. Você recebe metade do preço de volta. (Para remover um habitat, clique nele sem ferramenta.)", "<b>Quitar:</b> haz clic en una decoración o camino para quitarlo. Recuperas la mitad del precio. (Para quitar un hábitat, haz clic en él sin herramienta.)" },
	-- Ajustes
	["⚙️ Settings"] = { "⚙️ Ajustes", "⚙️ Ajustes" },
	["🎵 Music"] = { "🎵 Música", "🎵 Música" },
	["🔊 Sound Effects"] = { "🔊 Efeitos sonoros", "🔊 Efectos de sonido" },
	["🌐 Language"] = { "🌐 Idioma", "🌐 Idioma" },
	["📱 Low Graphics"] = { "📱 Gráficos leves", "📱 Gráficos ligeros" },
	["Turns off shadows, bloom, decorative particles and extra animations for weaker phones and PCs."] = { "Desliga sombras, brilho, partículas decorativas e animações extras em celulares e PCs mais fracos.", "Desactiva sombras, resplandor, partículas decorativas y animaciones extra en móviles y PCs más débiles." },
	["ON"] = { "LIGADO", "SÍ" },
	["OFF"] = { "DESLIGADO", "NO" },
	["Muted"] = { "Mudo", "Silencio" },
	-- Clima
	["Clear"] = { "Céu limpo", "Despejado" },
	["Rain"] = { "Chuva", "Lluvia" },
	["Thunderstorm"] = { "Tempestade", "Tormenta" },
	["Starlight Night"] = { "Noite Estrelada", "Noche Estrellada" },
	["Meteor Shower"] = { "Chuva de Meteoros", "Lluvia de Meteoros" },
	["Soaked"] = { "Encharcado", "Empapado" },
	["Electrified"] = { "Eletrizado", "Electrizado" },
	["Starlight"] = { "Estelar", "Estelar" },
	["Cosmic"] = { "Cósmico", "Cósmico" },
	["%s %s! Animals in habitats may become %s (x%s 💰)."] = { "%s %s! Animais nos habitats podem ficar %s (x%s 💰).", "¡%s %s! Los animales en los hábitats pueden volverse %s (x%s 💰)." },
	["☀️ The weather cleared up."] = { "☀️ O tempo abriu.", "☀️ El cielo se despejó." },
	["%s %d animal(s) became %s! (x%s 💰)"] = { "%s %d animal(is) ficou(aram) %s! (x%s 💰)", "¡%s %d animal(es) se volvió(eron) %s! (x%s 💰)" },
	-- Loja Zoo Decor & Builds
	["🛍️ Zoo Decor & Builds"] = { "🛍️ Zoo Decor & Builds", "🛍️ Zoo Decor & Builds" },
	["🏛️ Buildings"] = { "🏛️ Construções", "🏛️ Construcciones" },
	["🪑 Props"] = { "🪑 Mobília", "🪑 Mobiliario" },
	["Open catalog"] = { "Abrir catálogo", "Abrir catálogo" },
	["Buy and place buildings, props and nature on your land. You pay when you place it."] = { "Compre e coloque construções, mobília e natureza no seu terreno. Você paga ao posicionar.", "Compra y coloca construcciones, mobiliario y naturaleza en tu terreno. Pagas al colocarlo." },
	["Click your land to place: %s (R to rotate)"] = { "Clique no seu terreno para colocar: %s (R para girar)", "Haz clic en tu terreno para colocar: %s (R para girar)" },
	["Gift Shop"] = { "Loja de Souvenirs", "Tienda de Regalos" }, ["Snack Stand"] = { "Barraca de Lanches", "Puesto de Comida" },
	["Watchtower"] = { "Torre de Observação", "Torre de Vigía" }, ["Gazebo"] = { "Coreto", "Quiosco" },
	["Savanna Archway"] = { "Portal da Savana", "Portal de la Sabana" }, ["Forest Archway"] = { "Portal da Floresta", "Portal del Bosque" },
	["Polar Archway"] = { "Portal Polar", "Portal Polar" }, ["Park Bench"] = { "Banco de Parque", "Banco de Parque" },
	["Paw Trash Bin"] = { "Lixeira de Patinha", "Papelera de Huellita" }, ["Grand Fountain"] = { "Fonte Grande", "Fuente Grande" },
	["Golden Lion Statue"] = { "Estátua de Leão Dourado", "Estatua de León Dorado" }, ["Stone Bear Statue"] = { "Estátua de Urso de Pedra", "Estatua de Oso de Piedra" },
	["Balloon Cart"] = { "Carrinho de balões", "Carrito de globos" },
	-- Expansão de lotes
	["West Wing"] = { "Ala Oeste", "Ala Oeste" }, ["East Wing"] = { "Ala Leste", "Ala Este" }, ["North Wing"] = { "Ala Norte", "Ala Norte" },
	["Unlock (💰%s)"] = { "Desbloquear (💰%s)", "Desbloquear (💰%s)" },
	["🎉 %s unlocked! You can build there now."] = { "🎉 %s desbloqueada! Agora você pode construir lá.", "🎉 ¡%s desbloqueada! Ya puedes construir allí." },
	-- Sprint 1: biomas e animais novos
	["Jungle"] = { "Selva", "Selva" }, ["Volcanic"] = { "Vulcânico", "Volcánico" },
	["Gorilla"] = { "Gorila", "Gorila" }, ["Gorillas"] = { "Gorilas", "Gorilas" },
	["Panda"] = { "Panda", "Panda" }, ["Pandas"] = { "Pandas", "Pandas" },
	["Fire Salamander"] = { "Salamandra-de-fogo", "Salamandra de fuego" }, ["Fire Salamanders"] = { "Salamandras-de-fogo", "Salamandras de fuego" },
	["Lava Turtle"] = { "Tartaruga de Lava", "Tortuga de Lava" }, ["Lava Turtles"] = { "Tartarugas de Lava", "Tortugas de Lava" },
	["Phoenix"] = { "Fênix", "Fénix" }, ["Phoenixes"] = { "Fênix", "Fénix" },
	["Magma Dragon"] = { "Dragão de Magma", "Dragón de Magma" }, ["Magma Dragons"] = { "Dragões de Magma", "Dragones de Magma" },
	["Herbivore (bamboo)"] = { "Herbívoro (bambu)", "Herbívoro (bambú)" }, ["Carnivore (insects)"] = { "Carnívoro (insetos)", "Carnívoro (insectos)" },
	["Omnivore"] = { "Onívoro", "Omnívoro" },
	-- Quests, ganhos offline e ZooDex
	["Quests"] = { "Missões", "Misiones" }, ["📜 Quests"] = { "📜 Missões", "📜 Misiones" },
	["Adopt %d animals"] = { "Adote %d animais", "Adopta %d animales" },
	["Place %d decorations"] = { "Coloque %d decorações", "Coloca %d decoraciones" },
	["Feed your animals %d times"] = { "Alimente seus animais %d vezes", "Alimenta a tus animales %d veces" },
	["Build %d new habitats"] = { "Construa %d habitats novos", "Construye %d hábitats nuevos" },
	["Witness %d special weather event"] = { "Presencie %d clima especial", "Presencia %d clima especial" },
	["Earn %s coins"] = { "Ganhe %s moedas", "Gana %s monedas" },
	["Complete quests for coins or a luck boost. A new quest appears as soon as you claim one."] = { "Complete missões para ganhar moedas ou um bônus de sorte. Uma missão nova aparece assim que você resgata uma.", "Completa misiones para ganar monedas o un bono de suerte. Aparece una nueva en cuanto reclamas una." },
	["🎁 🍀 Luck boost (%d min): better rarity and mutations when adopting"] = { "🎁 🍀 Bônus de sorte (%d min): raridade e mutações melhores ao adotar", "🎁 🍀 Bono de suerte (%d min): mejor rareza y mutaciones al adoptar" },
	["🎁 💰 %s coins"] = { "🎁 💰 %s moedas", "🎁 💰 %s monedas" },
	["Claim"] = { "Resgatar", "Reclamar" }, ["In progress"] = { "Em andamento", "En progreso" },
	["🌙 Welcome back!"] = { "🌙 Bem-vindo de volta!", "🌙 ¡Bienvenido de nuevo!" },
	["While you were away for %s, your zoo kept earning:"] = { "Enquanto você esteve fora por %s, seu zoo continuou rendendo:", "Mientras estuviste fuera %s, tu zoo siguió ganando:" },
	["Offline earnings count up to 6 hours at half speed."] = { "Os ganhos offline contam até 6 horas, pela metade da renda.", "Las ganancias sin conexión cuentan hasta 6 horas, a mitad de velocidad." },
	["Collect"] = { "Coletar", "Recoger" },
	["+%s coins collected!"] = { "+%s moedas coletadas!", "¡+%s monedas recogidas!" },
	["🍀 Luck boost active: %s"] = { "🍀 Bônus de sorte ativo: %s", "🍀 Bono de suerte activo: %s" },
	["📚 ZooDex"] = { "📚 ZooDex", "📚 ZooDex" },
	["Discovered: <b>%d/%d</b> animals · complete a biome for a permanent +10%% income"] = { "Descobertos: <b>%d/%d</b> animais · complete um bioma para +10%% de renda permanente", "Descubiertos: <b>%d/%d</b> animales · completa un bioma para +10%% de ingresos permanentes" },
	["🍀 Lucky! You got a %s %s!"] = { "🍀 Sorte! Você ganhou: %s %s!", "🍀 ¡Suerte! Conseguiste: %s %s!" },
	["🌦️ <b>Weather mutations:</b> rain, storms, starlight and meteors can mark your animals with extra mutations. They stack, up to x6 income in total."] = { "🌦️ <b>Mutações de clima:</b> chuva, tempestades, noites estreladas e meteoros podem marcar seus animais com mutações extras. Elas se acumulam até x6 de renda no total.", "🌦️ <b>Mutaciones de clima:</b> la lluvia, las tormentas, las noches estrelladas y los meteoros pueden marcar a tus animales con mutaciones extra. Se acumulan hasta x6 de ingresos en total." },
	-- Rankings e visitas
	["Visit"] = { "Visitar", "Visitar" },
	["🧭 Visit Zoos"] = { "🧭 Visitar Zoos", "🧭 Visitar Zoos" },
	["Visit other zoos in this server and leave a like! ❤️"] = { "Visite outros zoos deste servidor e deixe uma curtida! ❤️", "¡Visita otros zoos de este servidor y deja un me gusta! ❤️" },
	["Nobody else is here yet. Invite your friends!"] = { "Ainda não tem mais ninguém aqui. Chame seus amigos!", "Aún no hay nadie más aquí. ¡Invita a tus amigos!" },
	["<b>%s's Zoo</b>  ❤️ %d"] = { "<b>Zoo de %s</b>  ❤️ %d", "<b>Zoo de %s</b>  ❤️ %d" },
	["❤️ Like"] = { "❤️ Curtir", "❤️ Me gusta" },
	["Liked ✓"] = { "Curtido ✓", "Te gusta ✓" },
	["%s liked your zoo! ❤️"] = { "%s curtiu o seu zoo! ❤️", "¡A %s le gustó tu zoo! ❤️" },
	["🏆 Richest Zoos"] = { "🏆 Zoos Mais Ricos", "🏆 Zoos Más Ricos" },
	["🧬 Most Mutations"] = { "🧬 Mais Mutações", "🧬 Más Mutaciones" },
	["Global Top 10"] = { "Top 10 Global", "Top 10 Global" },
	["Server Top 10"] = { "Top 10 do Servidor", "Top 10 del Servidor" },
	["No zoos yet"] = { "Nenhum zoo ainda", "Aún no hay zoos" },
	-- Nomes
	["Capybara"] = { "Capivara", "Carpincho" }, ["Capybaras"] = { "Capivaras", "Carpinchos" },
	["Zebra"] = { "Zebra", "Cebra" }, ["Zebras"] = { "Zebras", "Cebras" },
	["Penguin"] = { "Pinguim", "Pingüino" }, ["Penguins"] = { "Pinguins", "Pingüinos" },
	["Toucan"] = { "Tucano", "Tucán" }, ["Toucans"] = { "Tucanos", "Tucanes" },
	["Lion"] = { "Leão", "León" }, ["Lions"] = { "Leões", "Leones" },
	["Jaguar"] = { "Onça", "Jaguar" }, ["Jaguars"] = { "Onças", "Jaguares" },
	["Polar Bear"] = { "Urso-polar", "Oso polar" }, ["Polar Bears"] = { "Ursos-polares", "Osos polares" },
	["Savanna"] = { "Savana", "Sabana" }, ["Forest"] = { "Floresta", "Bosque" }, ["Polar"] = { "Polar", "Polar" },
	["Herbivore"] = { "Herbívoro", "Herbívoro" }, ["Carnivore"] = { "Carnívoro", "Carnívoro" },
	["Carnivore (fish)"] = { "Carnívoro (peixe)", "Carnívoro (pescado)" }, ["Omnivore (fruit)"] = { "Onívoro (frutas)", "Omnívoro (frutas)" },
	["Common"] = { "Comum", "Común" }, ["Rare"] = { "Raro", "Raro" }, ["Epic"] = { "Épico", "Épico" },
	["Legendary"] = { "Lendário", "Legendario" }, ["Mythic"] = { "Mítico", "Mítico" },
	["Giant"] = { "Gigante", "Gigante" }, ["Golden"] = { "de Ouro", "de Oro" }, ["Frost"] = { "de Gelo", "de Hielo" }, ["Rainbow"] = { "Arco-íris", "Arcoíris" },
	["Lamp Post"] = { "Poste", "Farola" }, ["Fallen Log"] = { "Tronco caído", "Tronco caído" }, ["Balloon Cart"] = { "Carrinho de balões", "Carrito de globos" },
	["Acacia Tree"] = { "Acácia", "Acacia" }, ["Flower Bed"] = { "Canteiro de flores", "Macizo de flores" }, ["Bush"] = { "Arbusto", "Arbusto" },
	["Stone Path"] = { "Caminho de pedra", "Camino de piedra" }, ["Snow Pile"] = { "Monte de neve", "Montón de nieve" }, ["Pond"] = { "Lago", "Estanque" },
	["Fountain"] = { "Fonte", "Fuente" }, ["Bench"] = { "Banco", "Banco" }, ["Pine Tree"] = { "Pinheiro", "Pino" }, ["Toy Ball"] = { "Bola", "Pelota" },
	["Tall Grass"] = { "Capim alto", "Hierba alta" }, ["Big Rock"] = { "Pedra grande", "Roca grande" }, ["Ice Block"] = { "Bloco de gelo", "Bloque de hielo" },
	["Sand Path"] = { "Caminho de areia", "Camino de arena" }, ["Oak Tree"] = { "Carvalho", "Roble" },
}

-- Mensagens do servidor: { padrão em inglês, pt, es }. {1}, {2} = trechos capturados (também traduzidos).
local M = {
	{ "^You need (%d+) coins$", "Você precisa de {1} moedas", "Necesitas {1} monedas" },
	{ "^(%a+) habitat built! %((%-%d+)%)$", "Habitat de {1} construído! ({2})", "¡Hábitat de {1} construido! ({2})" },
	{ "^Removed %((%+%d+)%)$", "Removido ({1})", "Quitado ({1})" },
	{ "^Habitat removed %((%+%d+)%)%. The animals went back to your inventory%.$", "Habitat removido ({1}). Os animais voltaram para o inventário.", "Hábitat quitado ({1}). Los animales volvieron a tu inventario." },
	{ "^Habitat removed %((%+%d+)%)$", "Habitat removido ({1})", "Hábitat quitado ({1})" },
	{ "^%+(%d+) coins!$", "+{1} moedas!", "¡+{1} monedas!" },
	{ "^Visiting (.+)'s zoo!$", "Visitando o zoo de {1}!", "¡Visitando el zoo de {1}!" },
	{ "^You liked (.+)'s zoo!$", "Você curtiu o zoo de {1}!", "¡Le diste me gusta al zoo de {1}!" },
	{ "^Fed! %((%-%d+)%)$", "Alimentados! ({1})", "¡Alimentados! ({1})" },
	{ "^Groups of (.+)$", "Grupos de {1}", "Grupos de {1}" },
	{ "^Plot cleared%. (%d+) animals went back to your inventory%.$", "Terreno limpo. {1} animais voltaram para o inventário.", "Terreno limpio. {1} animales volvieron a tu inventario." },
}
local EXACT = {
	["Invalid spot"] = { "Lugar inválido", "Lugar no válido" },
	["Invalid habitat type"] = { "Tipo de habitat inválido", "Tipo de hábitat no válido" },
	["Habitat not found"] = { "Habitat não encontrado", "Hábitat no encontrado" },
	["Unknown item"] = { "Item desconhecido", "Objeto desconocido" },
	["Decoration limit reached"] = { "Limite de decorações atingido", "Límite de decoraciones alcanzado" },
	["Decoration not found"] = { "Decoração não encontrada", "Decoración no encontrada" },
	["These animals have already gone to another zoo"] = { "Esses animais já foram para outro zoo", "Estos animales ya se fueron a otro zoo" },
	["Invalid offer"] = { "Oferta inválida", "Oferta no válida" },
	["None left in this rotation"] = { "Não sobrou nenhum nesta rodada", "No quedan en esta ronda" },
	["You don't have this animal"] = { "Você não tem esse animal", "No tienes este animal" },
	["This habitat is full"] = { "Este habitat está cheio", "Este hábitat está lleno" },
	["Animal not found"] = { "Animal não encontrado", "Animal no encontrado" },
	["No animals to feed"] = { "Não há animais para alimentar", "No hay animales que alimentar" },
	["This habitat already has a keeper"] = { "Este habitat já tem um tratador", "Este hábitat ya tiene cuidador" },
	["Keeper hired! They will feed the animals for you."] = { "Tratador contratado! Ele vai alimentar os animais por você.", "¡Cuidador contratado! Alimentará a los animales por ti." },
	["Saving is off in this server (publish the game to enable it)."] = { "O salvamento está desligado neste servidor (publique o jogo para ativar).", "El guardado está desactivado en este servidor (publica el juego para activarlo)." },
	["Habitats must be at least 3x3"] = { "Habitats precisam ter pelo menos 3x3", "Los hábitats deben medir al menos 3x3" },
	["Habitats can be at most 12x12"] = { "Habitats podem ter no máximo 12x12", "Los hábitats pueden medir como máximo 12x12" },
	["Build inside your land"] = { "Construa dentro do seu terreno", "Construye dentro de tu terreno" },
	["There is already a habitat here"] = { "Já existe um habitat aqui", "Ya hay un hábitat aquí" },
	["Remove the path first"] = { "Remova o caminho primeiro", "Quita el camino primero" },
	["A decoration is in the way"] = { "Uma decoração está no caminho", "Una decoración estorba" },
	["Place it inside your land"] = { "Coloque dentro do seu terreno", "Colócalo dentro de tu terreno" },
	["Something is already here"] = { "Já tem algo aqui", "Ya hay algo aquí" },
	["Place it fully inside or outside a habitat"] = { "Coloque totalmente dentro ou fora de um habitat", "Colócalo totalmente dentro o fuera de un hábitat" },
	["Build it outside habitats"] = { "Construa fora dos habitats", "Constrúyelo fuera de los hábitats" },
	["Unlock this wing first"] = { "Desbloqueie esta ala primeiro", "Desbloquea esta ala primero" },
	["You can't build on the wall"] = { "Não dá para construir no muro", "No puedes construir sobre el muro" },
	["This is not your zoo"] = { "Este não é o seu zoo", "Este no es tu zoo" },
	["Already unlocked"] = { "Já desbloqueada", "Ya desbloqueada" },
	["Nothing to collect"] = { "Nada para coletar", "Nada que recoger" },
	["Quest not found"] = { "Missão não encontrada", "Misión no encontrada" },
	["Quest not finished yet"] = { "A missão ainda não terminou", "La misión aún no está completa" },
	["Luck boost active!"] = { "Bônus de sorte ativado!", "¡Bono de suerte activado!" },
	["This player left the server"] = { "Esse jogador saiu do servidor", "Ese jugador salió del servidor" },
	["You can't like your own zoo"] = { "Você não pode curtir o próprio zoo", "No puedes darle me gusta a tu propio zoo" },
	["You already liked this zoo today"] = { "Você já curtiu este zoo hoje", "Ya le diste me gusta a este zoo hoy" },
	["Paths go outside habitats"] = { "Caminhos ficam fora dos habitats", "Los caminos van fuera de los hábitats" },
	["Your zoo is still loading"] = { "Seu zoo ainda está carregando", "Tu zoo aún se está cargando" },
	["Too fast!"] = { "Rápido demais!", "¡Demasiado rápido!" },
	["Something went wrong"] = { "Algo deu errado", "Algo salió mal" },
}

local function index()
	return current == "pt" and 1 or current == "es" and 2 or nil
end

function Localization.Get(text)
	if type(text) ~= "string" then return text end
	local i = index()
	if not i then return text end
	local t = S[text] or EXACT[text]
	return t and t[i] or text
end

-- O texto é uma chave conhecida? (o cliente marca esses rótulos para traduzir de novo ao trocar o idioma)
function Localization.Has(text)
	return type(text) == "string" and S[text] ~= nil
end

-- Mensagens vindas do servidor
function Localization.Message(text)
	if type(text) ~= "string" then return text end
	local i = index()
	if not i then return text end
	if S[text] or EXACT[text] then return Localization.Get(text) end
	for _, m in ipairs(M) do
		local caps = { text:match(m[1]) }
		if caps[1] then
			return (m[i + 1]:gsub("{(%d)}", function(n) return Localization.Get(caps[tonumber(n)]) end))
		end
	end
	return text
end

-- Nome com mutação: "Golden Lion" / "Leão de Ouro" / "León de Oro"
function Localization.VariantName(speciesName, mutation)
	local name = Localization.Get(speciesName)
	if not mutation or mutation == "Normal" then return name end
	if current == "en" then return mutation .. " " .. name end
	return name .. " " .. Localization.Get(mutation)
end

function Localization.GetLanguage()
	return current
end

function Localization.IsValid(lang)
	return table.find(Localization.LANGUAGES, lang) ~= nil
end

function Localization.SetLanguage(lang)
	if not Localization.IsValid(lang) or lang == current then return end
	current = lang
	changed:Fire(lang)
end

return Localization
