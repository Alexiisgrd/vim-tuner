" autoload/tuner/vimopts.vim - the Vim options shown under the 'vim' entry
" License: MIT (see LICENSE)

let s:save_cpo = &cpo
set cpo&vim

" [name, type, default, description, choices]
" Defaults are the Vim defaults (with 'nocompatible'); '' type means bool.
let s:options = [
      \ ['autoindent', 'bool', 0, 'Copy the indent of the current line when starting a new line.'],
      \ ['background', 'choice', '', 'Tell Vim if the background of the terminal is dark or light.', ['dark', 'light']],
      \ ['colorcolumn', 'string', '', 'Screen columns to highlight, e.g. "80" or "+1".'],
      \ ['cursorcolumn', 'bool', 0, 'Highlight the screen column of the cursor.'],
      \ ['cursorline', 'bool', 0, 'Highlight the screen line of the cursor.'],
      \ ['expandtab', 'bool', 0, 'Insert spaces instead of a <Tab> character.'],
      \ ['hidden', 'bool', 0, 'Keep a buffer loaded when it is abandoned, instead of unloading it.'],
      \ ['hlsearch', 'bool', 0, 'Highlight all the matches of the last search pattern.'],
      \ ['ignorecase', 'bool', 0, 'Ignore case in search patterns.'],
      \ ['incsearch', 'bool', 0, 'Show the match while typing a search pattern.'],
      \ ['laststatus', 'choice', 1, 'When to show a status line: 0 never, 1 with two windows or more, 2 always.', [0, 1, 2]],
      \ ['list', 'bool', 0, 'Show tabs and trailing spaces (see ''listchars'').'],
      \ ['mouse', 'choice', '', 'Enable the mouse: "" never, "a" in all modes, "n" normal, "nv" normal and visual.', ['', 'a', 'n', 'nv', 'nvi']],
      \ ['number', 'bool', 0, 'Show the line number in front of each line.'],
      \ ['relativenumber', 'bool', 0, 'Show the line number relative to the cursor line.'],
      \ ['ruler', 'bool', 0, 'Show the line and column number of the cursor.'],
      \ ['scrolloff', 'number', 0, 'Minimal number of screen lines to keep above and below the cursor.'],
      \ ['shiftwidth', 'number', 8, 'Number of spaces used by each step of (auto)indent.'],
      \ ['showcmd', 'bool', 0, 'Show the command being typed in the last line of the screen.'],
      \ ['signcolumn', 'choice', 'auto', 'When to draw the sign column.', ['auto', 'yes', 'no']],
      \ ['smartcase', 'bool', 0, 'Do not ignore case when the pattern contains upper case letters.'],
      \ ['softtabstop', 'number', 0, 'Number of spaces that a <Tab> counts for while editing.'],
      \ ['spell', 'bool', 0, 'Enable spell checking.'],
      \ ['splitbelow', 'bool', 0, 'Put the new window below the current one when splitting.'],
      \ ['splitright', 'bool', 0, 'Put the new window right of the current one when splitting.'],
      \ ['tabstop', 'number', 8, 'Number of spaces that a <Tab> in the file counts for.'],
      \ ['textwidth', 'number', 0, 'Maximum width of inserted text, 0 to disable.'],
      \ ['wildmenu', 'bool', 0, 'Show the matches above the command line when completing with <Tab>.'],
      \ ['wrap', 'bool', 1, 'Wrap the lines longer than the width of the window.'],
      \ ]

function! tuner#vimopts#list() abort
  let res = []
  for o in s:options
    if !exists('+' . o[0])
      continue
    endif
    let item = {'key': '&' . o[0], 'type': o[1], 'description': o[3],
          \ 'description_fr': tuner#french#vim(o[0]),
          \ 'has_default': o[0] !=# 'background', 'default': o[2], 'plugin': 'vim'}
    if len(o) > 4
      let item.choices = o[4]
    endif
    call add(res, item)
  endfor
  return res
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
