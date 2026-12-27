# vim-tuner

[English](README.md) | Français

Régler les options de vos **plugins** et de **Vim** dans un menu, sans fouiller
dans les fichiers d'aide ni modifier votre vimrc à la main.

Lancez `:Tuner` : une boîte s'ouvre au milieu de l'écran avec vos plugins.
Ouvrez-en un, changez ses options avec quelques touches : le changement
s'applique tout de suite et il est enregistré dans votre vimrc.

![demo](assets/demo.gif)

- **Trouve les options tout seul**, en lisant le fichier d'aide et le code de
  chaque plugin : noms, descriptions, valeurs par défaut, genres de valeur. Les
  auteurs de plugins peuvent aussi [déclarer leurs
  options](#pour-les-auteurs-de-plugins) pour un meilleur menu.
- **Enregistre dans votre vimrc**, dans un bloc clairement marqué, et ne touche
  jamais au reste du fichier. Une copie est faite avant.
- **Les options de Vim aussi** : number, tabstop, background, mouse... sous
  l'entrée `vim`.
- **En français si vous voulez** : une option met [le menu et les descriptions
  en français](#en-français).
- **Activer ou désactiver des plugins** installés avec Pathogen.
- Marche avec **tous les Vim depuis 8.0.0000**. Vim 8.0 n'a pas de fenêtres
  popup : la boîte est dessinée dans une page d'onglets temporaire ; tout est
  remis en place à la fermeture. Testé sur Vim 8.0.0000 et sur le dernier Vim.
- Interface en **ASCII simple** : correcte dans tous les terminaux, même
  anciens.

## Captures d'écran

| Les plugins | Les options d'un plugin |
| --- | --- |
| ![plugins](assets/plugins.png) | ![options](assets/options.png) |

| Les options de Vim | Désactiver un plugin (Pathogen) |
| --- | --- |
| ![options de vim](assets/vim-options.png) | ![désactiver](assets/disable.png) |

Ce qui arrive dans le vimrc :

![vimrc](assets/vimrc.png)

Dans Vim 8.0.0000, avec les couleurs par défaut :

![vim 8.0](assets/vim80.png)

## Installation

Le dépôt suit l'organisation habituelle des plugins : toutes les méthodes
conviennent.

### [Pathogen](https://github.com/tpope/vim-pathogen)

```sh
cd ~/.vim/bundle
git clone https://github.com/Alexiisgrd/vim-tuner.git
```

Lancez ensuite `:Helptags` une fois pour créer les index de l'aide.

### Paquets natifs de Vim 8

Aucun gestionnaire de plugins n'est nécessaire (voir `:help packages`) :

```sh
mkdir -p ~/.vim/pack/plugins/start
cd ~/.vim/pack/plugins/start
git clone https://github.com/Alexiisgrd/vim-tuner.git
vim -u NONE -c 'helptags vim-tuner/doc' -c q
```

### [vim-plug](https://github.com/junegunn/vim-plug)

```vim
Plug 'Alexiisgrd/vim-tuner'
```

Puis `:PlugInstall`.

### [Vundle](https://github.com/VundleVim/Vundle.vim)

```vim
Plugin 'Alexiisgrd/vim-tuner'
```

Puis `:PluginInstall`.

### [minpac](https://github.com/k-takata/minpac)

```vim
call minpac#add('Alexiisgrd/vim-tuner')
```

Puis `:call minpac#update()`.

### [dein.vim](https://github.com/Shougo/dein.vim)

```vim
call dein#add('Alexiisgrd/vim-tuner')
```

Puis `:call dein#install()`.

### À la main

Copiez `plugin/`, `autoload/` et `doc/` dans `~/.vim/` (ou `vimfiles\` sous
Windows), puis lancez `:helptags ~/.vim/doc`.

## Utilisation

| Commande                | Action                                       |
| ----------------------- | -------------------------------------------- |
| `:Tuner`                | ouvrir la liste des plugins                  |
| `:Tuner vim-spacefind`  | ouvrir les options d'un plugin (`<Tab>` complète) |
| `:Tuner vim`            | ouvrir les options de Vim lui-même           |

Il n'y a pas de touche par défaut. Pour en choisir une :

```vim
nmap <Leader>t <Plug>(tuner)
```

Les touches dans le menu :

| Touche                  | Liste des plugins             | Liste des options                |
| ----------------------- | ----------------------------- | -------------------------------- |
| `j` `k` `<Down>` `<Up>` | bouger                        | bouger                           |
| `<CR>`                  | montrer les options du plugin | taper une nouvelle valeur, ou choisir dans la liste |
| `<Space>`               | activer / désactiver (Pathogen) | on/off, ou choix suivant       |
| `+` `-`                 |                               | changer un nombre ou un choix    |
| `r`                     | effacer tous ses réglages enregistrés | remettre l'option par défaut |
| `?`                     | aide du plugin                | aide de l'option                 |
| `/`                     | filtrer, et chercher les options de tous les plugins | filtrer |
| `<Esc>`                 | fermer                        | revenir aux plugins              |
| `h` `<BS>`              |                               | revenir aux plugins              |
| `q`                     | fermer                        | fermer                           |

Dans la liste des options, un `*` marque celles qui sont enregistrées dans
votre vimrc, et les valeurs par défaut sont estompées.

**Choisir dans une liste** : pour une option à choix, `<CR>` les montre tous ;
choisissez avec `<Up>` `<Down>` et `<CR>`, ou sortez avec `<Esc>`. Pour un
thème de couleurs (comme ceux de
[vim-coolor](https://github.com/Alexiisgrd/vim-coolor)), `<CR>` applique le
thème et reste dans la liste, avec le code derrière dans ses nouvelles
couleurs : essayez-les l'un après l'autre, `<Esc>` à la fin.

![choix](assets/choices.png)

**Chercher une option dans tous les plugins** : dans la liste des plugins, `/`
cherche aussi les options de tous vos plugins par leur nom. Tapez `/height` et
toutes les options nommées `...height...` apparaissent sous la forme `plugin:
option`. Changez-les sur place avec `<Space>`, `+`, `-`, ou pressez `<CR>` pour
ouvrir le plugin avec l'option sélectionnée.

![recherche](assets/search.png)

## En français

Le menu est en anglais par défaut. Pour le passer en français, tapez `/french`
dans la liste des plugins, `<CR>`, puis `<Space>` sur `tuner_french` ; ou, dans
votre vimrc :

```vim
let g:tuner_french = 1
```

Le menu, les descriptions des options et l'aide ouverte avec `?` sont alors en
français, sans accents pour les vieux terminaux. Un plugin sans texte français
garde ses descriptions.

![le menu en français](assets/french.png)

## Ce qui est enregistré

Tuner écrit dans `$MYVIMRC` (le plus souvent `~/.vimrc`), et seulement dans ses
propres blocs :

```vim
" >>> tuner-disabled >>> plugins disabled with :Tuner (vim-tuner)
let g:pathogen_blacklist = get(g:, 'pathogen_blacklist', []) + ['vim-foo']
" <<< tuner-disabled <<<
execute pathogen#infect()

" ... le reste de votre vimrc, intact ...

" >>> tuner >>> settings made with :Tuner, kept up to date by vim-tuner
set relativenumber
let g:spacefind_height = 14
" <<< tuner <<<
```

Les réglages vont à la fin du fichier : ils l'emportent donc sur les lignes
précédentes. Les plugins désactivés vont juste avant la ligne qui démarre
Pathogen, parce que Pathogen lit cette liste à son démarrage : désactiver un
plugin prend effet au prochain démarrage de Vim. Avant le premier changement de
chaque session de Vim, le vimrc est copié dans `vimrc.tuner.bak`.

## Comment les options sont trouvées

Pour chaque plugin, Tuner lit :

1. les options déclarées avec `tuner#register()` (voir plus bas) ;
2. les fichiers d'aide : chaque étiquette comme `*g:foo_size*` est une option,
le paragraphe qui suit sa description, la valeur après `Default:` sa valeur par
défaut ;
3. le code : chaque `get(g:, 'foo_size', 10)` ajoute une option ou une valeur
par défaut.

D'après la valeur par défaut, il devine le genre de valeur : on/off, nombre,
texte, ou n'importe quelle expression Vim (listes, dictionnaires...).

## Pour les auteurs de plugins

Déclarez vos options pour un menu précis : genres de valeur, choix,
descriptions. `silent!` garde votre plugin en état de marche sans Tuner :

```vim
silent! call tuner#register('vim-foo', {
      \ 'description': 'Does foo.',
      \ 'options': [
      \   {'name': 'foo_size', 'type': 'number', 'default': 10,
      \    'description': 'Size of the foo window.',
      \    'description_fr': 'Taille de la fenetre foo.'},
      \   {'name': 'foo_side', 'type': 'choice', 'default': 'left',
      \    'choices': ['left', 'right'], 'description': 'Where it opens.'},
      \ ]})
```

Types : `bool`, `number`, `string`, `choice`, `expr`. `choices` peut aussi être
le nom d'une fonction qui renvoie la liste. `description_fr` est le texte
montré par le menu en français. Deux clés facultatives laissent un plugin
garder la main sur ses réglages : `on_change`, une fonction appelée après
chaque changement, et `save: 0`, pour un plugin qui enregistre lui-même la
valeur ([vim-coolor](https://github.com/Alexiisgrd/vim-coolor) fait les deux).
Voir `:help tuner-register@fr`.

## Configuration

```vim
let g:tuner_french = 1               " le menu en français
let g:tuner_vimrc = '~/.vim/vimrc'   " où enregistrer (défaut : $MYVIMRC)
let g:tuner_backup = 0               " pas de copie vimrc.tuner.bak
let g:tuner_height = 16              " lignes de la liste
let g:tuner_background = 0           " pas de texte estompé derrière la boîte
```

Toutes les options et les groupes de coloration sont décrits dans `:help
tuner@fr`.

## Lancer les tests

```sh
test/run.sh                 # avec le vim de votre PATH
test/run.sh /path/to/vim    # avec un autre Vim, par exemple un Vim 8.0.0000
```

## Licence

MIT, voir [LICENSE](LICENSE).
