# vim-tuner

[English](README.md) | Francais

Regler les options de vos **plugins** et de **Vim** dans un menu, sans fouiller
dans les fichiers d'aide ni modifier votre vimrc a la main.

Lancez `:Tuner` : une boite s'ouvre au milieu de l'ecran avec vos plugins.
Ouvrez-en un, changez ses options avec quelques touches : le changement
s'applique tout de suite et il est enregistre dans votre vimrc.

![demo](assets/demo.gif)

- **Trouve les options tout seul**, en lisant le fichier d'aide et le code de
  chaque plugin : noms, descriptions, valeurs par defaut, genres de valeur. Les
  auteurs de plugins peuvent aussi [declarer leurs
  options](#pour-les-auteurs-de-plugins) pour un meilleur menu.
- **Enregistre dans votre vimrc**, dans un bloc clairement marque, et ne touche
  jamais au reste du fichier. Une copie est faite avant.
- **Les options de Vim aussi** : number, tabstop, background, mouse... sous
  l'entree `vim`.
- **En francais si vous voulez** : une option met [le menu et les descriptions
  en francais](#en-francais).
- **Activer ou desactiver des plugins** installes avec Pathogen.
- Marche avec **tous les Vim depuis 8.0.0000**. Vim 8.0 n'a pas de fenetres
  popup : la boite est dessinee dans une page d'onglets temporaire ; tout est
  remis en place a la fermeture. Teste sur Vim 8.0.0000 et sur le dernier Vim.
- Interface en **ASCII simple** : correcte dans tous les terminaux, meme
  anciens.

## Captures d'ecran

| Les plugins | Les options d'un plugin |
| --- | --- |
| ![plugins](assets/plugins.png) | ![options](assets/options.png) |

| Les options de Vim | Desactiver un plugin (Pathogen) |
| --- | --- |
| ![options de vim](assets/vim-options.png) | ![desactiver](assets/disable.png) |

Ce qui arrive dans le vimrc :

![vimrc](assets/vimrc.png)

Dans Vim 8.0.0000, avec les couleurs par defaut :

![vim 8.0](assets/vim80.png)

## Installation

Le depot suit l'organisation habituelle des plugins : toutes les methodes
conviennent.

### [Pathogen](https://github.com/tpope/vim-pathogen)

```sh
cd ~/.vim/bundle
git clone https://github.com/Alexiisgrd/vim-tuner.git
```

Lancez ensuite `:Helptags` une fois pour creer les index de l'aide.

### Paquets natifs de Vim 8

Aucun gestionnaire de plugins n'est necessaire (voir `:help packages`) :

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

### A la main

Copiez `plugin/`, `autoload/` et `doc/` dans `~/.vim/` (ou `vimfiles\` sous
Windows), puis lancez `:helptags ~/.vim/doc`.

## Utilisation

| Commande                | Action                                       |
| ----------------------- | -------------------------------------------- |
| `:Tuner`                | ouvrir la liste des plugins                  |
| `:Tuner vim-spacefind`  | ouvrir les options d'un plugin (`<Tab>` complete) |
| `:Tuner vim`            | ouvrir les options de Vim lui-meme           |

Il n'y a pas de touche par defaut. Pour en choisir une :

```vim
nmap <Leader>t <Plug>(tuner)
```

Les touches dans le menu :

| Touche                  | Liste des plugins             | Liste des options                |
| ----------------------- | ----------------------------- | -------------------------------- |
| `j` `k` `<Down>` `<Up>` | bouger                        | bouger                           |
| `<CR>`                  | montrer les options du plugin | taper une nouvelle valeur, ou choisir dans la liste |
| `<Space>`               | activer / desactiver (Pathogen) | on/off, ou choix suivant       |
| `+` `-`                 |                               | changer un nombre ou un choix    |
| `r`                     | effacer tous ses reglages enregistres | remettre l'option par defaut |
| `?`                     | aide du plugin                | aide de l'option                 |
| `/`                     | filtrer, et chercher les options de tous les plugins | filtrer |
| `<Esc>`                 | fermer                        | revenir aux plugins              |
| `h` `<BS>`              |                               | revenir aux plugins              |
| `q`                     | fermer                        | fermer                           |

Dans la liste des options, un `*` marque celles qui sont enregistrees dans
votre vimrc, et les valeurs par defaut sont estompees.

**Choisir dans une liste** : pour une option a choix, `<CR>` les montre tous ;
choisissez avec `<Up>` `<Down>` et `<CR>`, ou sortez avec `<Esc>`. Pour un
theme de couleurs (comme ceux de
[vim-coolor](https://github.com/Alexiisgrd/vim-coolor)), `<CR>` applique le
theme et reste dans la liste, avec le code derriere dans ses nouvelles
couleurs : essayez-les l'un apres l'autre, `<Esc>` a la fin.

![choix](assets/choices.png)

**Chercher une option dans tous les plugins** : dans la liste des plugins, `/`
cherche aussi les options de tous vos plugins par leur nom. Tapez `/height` et
toutes les options nommees `...height...` apparaissent sous la forme `plugin:
option`. Changez-les sur place avec `<Space>`, `+`, `-`, ou pressez `<CR>` pour
ouvrir le plugin avec l'option selectionnee.

![recherche](assets/search.png)

## En francais

Le menu est en anglais par defaut. Pour le passer en francais, tapez `/french`
dans la liste des plugins, `<CR>`, puis `<Space>` sur `tuner_french` ; ou, dans
votre vimrc :

```vim
let g:tuner_french = 1
```

Le menu, les descriptions des options et l'aide ouverte avec `?` sont alors en
francais, sans accents pour les vieux terminaux. Un plugin sans texte francais
garde ses descriptions.

![le menu en francais](assets/french.png)

## Ce qui est enregistre

Tuner ecrit dans `$MYVIMRC` (le plus souvent `~/.vimrc`), et seulement dans ses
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

Les reglages vont a la fin du fichier : ils l'emportent donc sur les lignes
precedentes. Les plugins desactives vont juste avant la ligne qui demarre
Pathogen, parce que Pathogen lit cette liste a son demarrage : desactiver un
plugin prend effet au prochain demarrage de Vim. Avant le premier changement de
chaque session de Vim, le vimrc est copie dans `vimrc.tuner.bak`.

## Comment les options sont trouvees

Pour chaque plugin, Tuner lit :

1. les options declarees avec `tuner#register()` (voir plus bas) ;
2. les fichiers d'aide : chaque etiquette comme `*g:foo_size*` est une option,
le paragraphe qui suit sa description, la valeur apres `Default:` sa valeur par
defaut ;
3. le code : chaque `get(g:, 'foo_size', 10)` ajoute une option ou une valeur
par defaut.

D'apres la valeur par defaut, il devine le genre de valeur : on/off, nombre,
texte, ou n'importe quelle expression Vim (listes, dictionnaires...).

## Pour les auteurs de plugins

Declarez vos options pour un menu precis : genres de valeur, choix,
descriptions. `silent!` garde votre plugin en etat de marche sans Tuner :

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

Types : `bool`, `number`, `string`, `choice`, `expr`. `choices` peut aussi etre
le nom d'une fonction qui renvoie la liste. `description_fr` est le texte
montre par le menu en francais. Deux cles facultatives laissent un plugin
garder la main sur ses reglages : `on_change`, une fonction appelee apres
chaque changement, et `save: 0`, pour un plugin qui enregistre lui-meme la
valeur ([vim-coolor](https://github.com/Alexiisgrd/vim-coolor) fait les deux).
Voir `:help tuner-register@fr`.

## Configuration

```vim
let g:tuner_french = 1               " le menu en francais
let g:tuner_vimrc = '~/.vim/vimrc'   " ou enregistrer (defaut : $MYVIMRC)
let g:tuner_backup = 0               " pas de copie vimrc.tuner.bak
let g:tuner_height = 16              " lignes de la liste
let g:tuner_background = 0           " pas de texte estompe derriere la boite
```

Toutes les options et les groupes de coloration sont decrits dans `:help
tuner@fr`.

## Lancer les tests

```sh
test/run.sh                 # avec le vim de votre PATH
test/run.sh /path/to/vim    # avec un autre Vim, par exemple un Vim 8.0.0000
```

## Licence

MIT, voir [LICENSE](LICENSE).
