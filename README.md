# vim-tuner

English | [French](README.fr.md)

Set the options of your **plugins** and of **Vim** in a menu, without
digging into help files or editing your vimrc by hand.

Run `:Tuner`: a box opens in the middle of the screen with your plugins.
Open one, change its options with a few keys: the change applies at once and
is saved in your vimrc.

![demo](assets/demo.gif)

- **Finds the options by itself**, by reading the help file and the code of
  each plugin: names, descriptions, default values, kinds of value. Plugin
  authors can also [declare their options](#for-plugin-authors) for a
  better menu.
- **Saves in your vimrc**, inside a clearly marked block, and never touches
  the rest of the file. A backup copy is made first.
- **Vim options too**: number, tabstop, background, mouse... under the
  `vim` entry.
- **In French if you want**: an option puts
  [the menu and the descriptions in French](#in-french).
- **Enable or disable plugins** installed with Pathogen.
- Works with **every Vim from 8.0.0000 on**. Vim 8.0 has no popup window,
  so the box is drawn in a temporary tab page; everything is restored when
  it closes. Tested on Vim 8.0.0000 and on the latest Vim.
- **Plain ASCII** interface: it looks right on any terminal, even an old one.

## Screenshots

| The plugins | The options of a plugin |
| --- | --- |
| ![plugins](assets/plugins.png) | ![options](assets/options.png) |

| The options of Vim | Disabling a plugin (Pathogen) |
| --- | --- |
| ![vim options](assets/vim-options.png) | ![disable](assets/disable.png) |

What ends up in the vimrc:

![vimrc](assets/vimrc.png)

Running in Vim 8.0.0000, with the default color scheme:

![vim 8.0](assets/vim80.png)

## Installation

The repository follows the standard plugin layout, so any method works.

### [Pathogen](https://github.com/tpope/vim-pathogen)

```sh
cd ~/.vim/bundle
git clone https://github.com/Alexiisgrd/vim-tuner.git
```

Then run `:Helptags` once to build the help tags.

### Vim 8 native packages

No plugin manager needed (see `:help packages`):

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

Then `:PlugInstall`.

### [Vundle](https://github.com/VundleVim/Vundle.vim)

```vim
Plugin 'Alexiisgrd/vim-tuner'
```

Then `:PluginInstall`.

### [minpac](https://github.com/k-takata/minpac)

```vim
call minpac#add('Alexiisgrd/vim-tuner')
```

Then `:call minpac#update()`.

### [dein.vim](https://github.com/Shougo/dein.vim)

```vim
call dein#add('Alexiisgrd/vim-tuner')
```

Then `:call dein#install()`.

### Manually

Copy `plugin/`, `autoload/` and `doc/` into `~/.vim/` (or `vimfiles\` on
Windows), then run `:helptags ~/.vim/doc`.

## Usage

| Command                 | Action                                       |
| ----------------------- | -------------------------------------------- |
| `:Tuner`                | open the list of plugins                     |
| `:Tuner vim-spacefind`  | open the options of a plugin (`<Tab>` completes) |
| `:Tuner vim`            | open the options of Vim itself               |

There is no default key. To choose one:

```vim
nmap <Leader>t <Plug>(tuner)
```

Keys in the menu:

| Key                     | Plugins list                  | Options list                     |
| ----------------------- | ----------------------------- | -------------------------------- |
| `j` `k` `<Down>` `<Up>` | move                          | move                             |
| `<CR>`                  | show the options of the plugin | type a new value, or pick from the list of choices |
| `<Space>`               | enable / disable (Pathogen)   | on/off, or next choice           |
| `+` `-`                 |                               | change a number or a choice      |
| `r`                     | reset all its saved options   | reset the option                 |
| `?`                     | help of the plugin            | help of the option               |
| `/`                     | filter, and search the options of every plugin | filter       |
| `<Esc>`                 | close                         | back to the plugins              |
| `h` `<BS>`              |                               | back to the plugins              |
| `q`                     | close                         | close                            |

In the list of options, a `*` marks the options saved in your vimrc, and
default values are dimmed.

**Pick from a list**: for an option with choices, `<CR>` shows them all;
choose with `<Up>` `<Down>` and `<CR>`, or leave with `<Esc>`. For a color
theme (like the ones of [vim-coolor](https://github.com/Alexiisgrd/vim-coolor)),
`<CR>` applies the theme and stays in the list, with the code behind in its
new colors: try them one after the other, `<Esc>` when done.

![choices](assets/choices.png)

**Search an option in every plugin**: in the list of plugins, `/` also looks
for the options of all your plugins by name. Type `/height` and every
option named like `...height...` shows up as `plugin: option`. Change it
right there with `<Space>`, `+`, `-`, or press `<CR>` to open its plugin with
the option selected.

![search](assets/search.png)

## In French

The menu is in English by default. To have it in French, type `/french` in the
list of plugins, `<CR>`, then `<Space>` on `tuner_french`; or, in your vimrc:

```vim
let g:tuner_french = 1
```

The menu, the descriptions of the options and the help opened with `?` are then
in French, without accents for old terminals. A plugin without French texts
keeps its descriptions.

![the menu in French](assets/french.png)

## What is saved

Tuner writes into `$MYVIMRC` (usually `~/.vimrc`) and only inside its own
blocks:

```vim
" >>> tuner-disabled >>> plugins disabled with :Tuner (vim-tuner)
let g:pathogen_blacklist = get(g:, 'pathogen_blacklist', []) + ['vim-foo']
" <<< tuner-disabled <<<
execute pathogen#infect()

" ... the rest of your vimrc, untouched ...

" >>> tuner >>> settings made with :Tuner, kept up to date by vim-tuner
set relativenumber
let g:spacefind_height = 14
" <<< tuner <<<
```

The settings go at the end of the file, so they win over earlier lines.
The disabled plugins go just before the line that starts Pathogen, because
Pathogen reads that list when it starts: disabling a plugin takes effect the
next time Vim starts. Before the first change of each Vim session, the vimrc
is copied to `vimrc.tuner.bak`.

## How options are found

For each plugin, Tuner reads:

1. the options declared with `tuner#register()` (see below);
2. the help files: every tag such as `*g:foo_size*` is an option, the
   paragraph after it its description, the value after `Default:` its
   default value;
3. the code: every `get(g:, 'foo_size', 10)` adds an option or a default.

From the default value it guesses the kind of value: on/off, number, text,
or any Vim expression (lists, dictionaries...).

## For plugin authors

Declare your options for a precise menu: kinds of value, choices,
descriptions. `silent!` keeps your plugin working without Tuner:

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

Types: `bool`, `number`, `string`, `choice`, `expr`. `choices` can also be
the name of a function that returns the list. `description_fr` is the text shown
by the menu in French. Two optional keys let a
plugin keep control of its settings: `on_change`, a function called after
each change, and `save: 0`, for a plugin that saves the value itself
([vim-coolor](https://github.com/Alexiisgrd/vim-coolor) does both). See
`:help tuner-register`.

## Configuration

```vim
let g:tuner_french = 1               " the menu in French
let g:tuner_vimrc = '~/.vim/vimrc'   " where to save (default: $MYVIMRC)
let g:tuner_backup = 0               " no vimrc.tuner.bak copy
let g:tuner_height = 16              " lines in the list
let g:tuner_background = 0           " no dimmed text behind the box
```

All options and highlight groups are described in `:help tuner`.

## Running the tests

```sh
test/run.sh                 # with the vim in your PATH
test/run.sh /path/to/vim    # with another Vim, e.g. a Vim 8.0.0000 build
```

## License

MIT, see [LICENSE](LICENSE).
