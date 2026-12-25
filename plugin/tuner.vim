" tuner.vim - set the options of your plugins and of Vim in a menu
" Run :Tuner, pick a plugin, change its options: they are saved in your vimrc.
" Requires: Vim 8.0 or later.
" License:  MIT (see LICENSE)

if exists('g:loaded_tuner') || &compatible || v:version < 800
  finish
endif
let g:loaded_tuner = 1

let s:save_cpo = &cpo
set cpo&vim

command! -nargs=? -complete=customlist,tuner#complete Tuner call tuner#open(<q-args>)

nnoremap <silent> <Plug>(tuner) :<C-u>call tuner#open('')<CR>

let &cpo = s:save_cpo
unlet s:save_cpo
