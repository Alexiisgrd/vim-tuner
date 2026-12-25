" autoload/tuner/vimrc.vim - read and write the settings in the vimrc
" License: MIT (see LICENSE)
"
" Two blocks are managed, nothing else in the file is touched:
"
"   " >>> tuner >>> ...           at the end of the file: the settings
"   let g:spacefind_height = 15
"   set number
"   " <<< tuner <<<
"
"   " >>> tuner-disabled >>> ...  just before 'execute pathogen#infect()',
"   let g:pathogen_blacklist = ...  because Pathogen reads it there
"   " <<< tuner-disabled <<<

let s:save_cpo = &cpo
set cpo&vim

let s:begin = '" >>> tuner >>> settings made with :Tuner, kept up to date by vim-tuner'
let s:end = '" <<< tuner <<<'
let s:dbegin = '" >>> tuner-disabled >>> plugins disabled with :Tuner (vim-tuner)'
let s:dend = '" <<< tuner-disabled <<<'
let s:pathogen = '^\s*\%(exe\%[cute]\|call\)\s\+pathogen#\%(infect\|runtime_append_all_bundles\)'

function! tuner#vimrc#path() abort
  if get(g:, 'tuner_vimrc', '') !=# ''
    return expand(g:tuner_vimrc)
  endif
  if $MYVIMRC !=# ''
    return $MYVIMRC
  endif
  return expand(has('win32') ? '~/_vimrc' : '~/.vimrc')
endfunction

function! s:find(lines, begin) abort
  let marker = matchstr(a:begin, '^" >>> \S\+ >>>')
  let first = -1
  let i = 0
  for line in a:lines
    if first < 0 && stridx(line, marker) == 0
      let first = i
    elseif first >= 0 && line ==# substitute(marker, '>>>', '<<<', 'g')
      return [first, i]
    endif
    let i += 1
  endfor
  return [-1, -1]
endfunction

" {'settings': {key: line}, 'disabled': [name, ...], 'pathogen': 0/1}
function! tuner#vimrc#read() abort
  let path = tuner#vimrc#path()
  let lines = filereadable(path) ? readfile(path) : []
  let res = {'settings': {}, 'disabled': [], 'pathogen': 0}
  let [first, last] = s:find(lines, s:begin)
  if first >= 0
    for line in lines[first + 1 : last - 1]
      let key = tuner#vimrc#key(line)
      if key !=# ''
        let res.settings[key] = line
      endif
    endfor
  endif
  let [first, last] = s:find(lines, s:dbegin)
  if first >= 0
    for line in lines[first + 1 : last - 1]
      let list = matchstr(line, '+\s*\zs\[.*\]\s*$')
      if list !=# ''
        try
          let res.disabled = eval(list)
        catch
        endtry
      endif
    endfor
  endif
  let res.pathogen = !empty(filter(copy(lines), 'v:val =~# s:pathogen'))
  return res
endfunction

" The setting a line is about: 'g:foo' for 'let g:foo = 1', '&number' for
" 'set nonumber', '' for anything else.
function! tuner#vimrc#key(line) abort
  let m = matchlist(a:line, '^\s*let\s\+\(g:[A-Za-z0-9_#]\+\)\s*=')
  if !empty(m)
    return m[1]
  endif
  let m = matchlist(a:line, '^\s*set\s\+\%(no\)\=\(\l\+\)\%([=&!]\|\s*$\)')
  if !empty(m) && exists('+' . m[1])
    return '&' . m[1]
  endif
  let m = matchlist(a:line, '^\s*set\s\+no\(\l\+\)\s*$')
  return empty(m) ? '' : '&' . m[1]
endfunction

" The line that sets {key} to {value}. {type} is the type of the option.
function! tuner#vimrc#line(key, value, type) abort
  if a:key =~# '^g:'
    return 'let ' . a:key . ' = ' . string(a:value)
  endif
  let name = a:key[1 :]
  if a:type ==# 'bool'
    return 'set ' . (a:value ? '' : 'no') . name
  endif
  return 'set ' . name . '=' . escape(a:value, ' \|"')
endfunction

" Write the settings and the disabled plugins into the vimrc.
" Return '' on success, or an error message.
function! tuner#vimrc#write(settings, disabled) abort
  let path = tuner#vimrc#path()
  let lines = filereadable(path) ? readfile(path) : []
  if get(g:, 'tuner_backup', 1) && !exists('s:backup_done') && filereadable(path)
    call writefile(readfile(path, 'b'), path . '.tuner.bak', 'b')
    let s:backup_done = 1
  endif

  " Settings: Vim options first, then the plugin variables.
  let keys = sort(filter(keys(a:settings), 'v:val =~# "^&"'))
        \ + sort(filter(keys(a:settings), 'v:val =~# "^g:"'))
  let block = map(keys, 'a:settings[v:val]')
  let [first, last] = s:find(lines, s:begin)
  if first >= 0
    call remove(lines, first, last)
    if empty(block) && first > 0 && first <= len(lines) && lines[first - 1] ==# ''
          \ && (first == len(lines) || lines[first] ==# '')
      call remove(lines, first - 1)
    endif
  else
    let first = len(lines)
    if !empty(block) && first > 0 && lines[-1] !=# ''
      call add(lines, '')
      let first += 1
    endif
  endif
  if !empty(block)
    call extend(lines, [s:begin] + block + [s:end], first)
  endif

  " Disabled plugins: just before the line that calls Pathogen.
  let [first, last] = s:find(lines, s:dbegin)
  if first >= 0
    call remove(lines, first, last)
  endif
  if !empty(a:disabled)
    let at = -1
    let i = 0
    for line in lines
      if line =~# s:pathogen
        let at = i
        break
      endif
      let i += 1
    endfor
    if at < 0
      return 'no "execute pathogen#infect()" line found in ' . path
    endif
    call extend(lines, [s:dbegin,
          \ 'let g:pathogen_blacklist = get(g:, ''pathogen_blacklist'', []) + '
          \ . string(a:disabled), s:dend], at)
  endif

  try
    call writefile(lines, path)
  catch
    return 'cannot write ' . path . ': ' . v:exception
  endtry
  return ''
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
