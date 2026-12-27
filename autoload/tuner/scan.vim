" autoload/tuner/scan.vim - find the installed plugins and their options
" License: MIT (see LICENSE)

let s:save_cpo = &cpo
set cpo&vim

" ------------------------------------------------------------------ plugins

function! s:norm(path) abort
  return substitute(resolve(fnamemodify(a:path, ':p')), '[/\\]$', '', '')
endfunction

function! s:is_plugin_dir(path) abort
  for sub in ['plugin', 'autoload', 'doc', 'ftplugin', 'syntax', 'colors']
    if isdirectory(a:path . '/' . sub)
      return 1
    endif
  endfor
  return 0
endfunction

" How the plugin is loaded, guessed from its path.
function! s:manager(path) abort
  if a:path =~# '[/\\]bundle[/\\][^/\\]\+$'
    return 'pathogen'
  elseif a:path =~# '[/\\]pack[/\\][^/\\]\+[/\\]start[/\\][^/\\]\+$'
    return 'pack'
  elseif a:path =~# '[/\\]pack[/\\][^/\\]\+[/\\]opt[/\\][^/\\]\+$'
    return 'opt'
  endif
  return 'rtp'
endfunction

" List the plugins: the ones in 'runtimepath', and the ones that exist on
" disk but are not loaded (disabled Pathogen bundles, optional packages).
" Each plugin: {'name', 'path', 'manager', 'loaded'}
function! tuner#scan#plugins() abort
  let skip = {}
  for dir in split(&packpath, ',') + [$VIMRUNTIME]
    let skip[s:norm(dir)] = 1
  endfor
  let res = []
  let seen = {}
  for dir in split(&runtimepath, ',')
    let path = s:norm(dir)
    if has_key(skip, path) || has_key(seen, path) || path =~# '[/\\]after$'
          \ || !s:is_plugin_dir(path)
      continue
    endif
    let seen[path] = 1
    call add(res, {'name': fnamemodify(path, ':t'), 'path': path,
          \ 'manager': s:manager(path), 'loaded': 1})
  endfor
  let vimruntime = s:norm($VIMRUNTIME)
  for root in split(&packpath, ',')
    " Skip the packages that come with Vim, unless they are loaded.
    if stridx(s:norm(root), vimruntime) == 0 || stridx(vimruntime, s:norm(root) . '/') == 0
      continue
    endif
    for dir in glob(root . '/bundle/*', 1, 1) + glob(root . '/pack/*/opt/*', 1, 1)
          \ + glob(root . '/pack/*/start/*', 1, 1)
      let path = s:norm(dir)
      if !isdirectory(path) || has_key(seen, path) || path =~# '\~$'
        continue
      endif
      let seen[path] = 1
      call add(res, {'name': fnamemodify(path, ':t'), 'path': path,
            \ 'manager': s:manager(path), 'loaded': 0})
    endfor
  endfor
  return sort(res, 's:by_name')
endfunction

function! s:by_name(a, b) abort
  let a = tolower(a:a.name)
  let b = tolower(a:b.name)
  return a ==# b ? 0 : a ># b ? 1 : -1
endfunction

" The description given to tuner#register(), or the first line of the
" first help file: '*foo.txt*  Does this.' -> 'Does this.' With 'fr' as
" second argument, the same in French: 'description_fr', or doc/foo.frx.
function! tuner#scan#summary(plugin, ...) abort
  let french = a:0 && a:1 ==# 'fr'
  let text = get(s:spec(a:plugin.name), french ? 'description_fr' : 'description', '')
  if text !=# ''
    return text
  endif
  for file in glob(a:plugin.path . '/doc/*.' . (french ? 'frx' : 'txt'), 1, 1)
    let first = get(readfile(file, '', 1), 0, '')
    let text = substitute(first, '\*\S\+\*', '', 'g')
    let text = substitute(text, '\s*vim:.*$', '', '')
    let text = substitute(text, '^\s\+\|\s\+$', '', 'g')
    if text !=# ''
      return text
    endif
  endfor
  return ''
endfunction

" ------------------------------------------------------------ help parsing

let s:tag_line = '^\s*\%(\*[^* \t]\+\*\s*\)\+$'

" The text after 'Default:' turned into a value: [1, value] or [0, ''].
function! tuner#scan#parse_default(text) abort
  let rest = matchstr(a:text, '\c\<default\%( value\)\=\s*\%(is\s\+\|:\|=\)\s*\zs.*')
  if rest ==# ''
    return [0, '']
  endif
  if rest =~# '^[''"]'
    let tok = matchstr(rest, '^\(["'']\).\{-}\1')
  elseif rest =~# '^\['
    let tok = matchstr(rest, '^\[.\{-}\]')
  elseif rest =~# '^{'
    let tok = matchstr(rest, '^{.\{-}}')
  else
    let tok = matchstr(rest, '^[^ \t,;)]\+')
    let tok = substitute(tok, '\.$', '', '')
  endif
  if tok ==# '' || tok =~# '^\a' && tok !~# '^v:\%(true\|false\)$'
    return [0, '']
  endif
  try
    return [1, eval(tok)]
  catch
    return [0, '']
  endtry
endfunction

" Find the g: variables documented in help lines: [{'key', 'description',
" 'has_default', 'default'}, ...]
function! tuner#scan#parse_doc(lines) abort
  let res = []
  let n = len(a:lines)
  let i = 0
  while i < n
    let tags = []
    call substitute(a:lines[i], '\*\(g:[A-Za-z_][A-Za-z0-9_#]*\)\*',
          \ '\=add(tags, submatch(1))', 'g')
    if empty(tags)
      let i += 1
      continue
    endif
    " Several tag lines in a row share the paragraph that follows them.
    let j = i
    if a:lines[i] =~# s:tag_line
      while j + 1 < n && a:lines[j + 1] =~# s:tag_line
        let j += 1
        call substitute(a:lines[j], '\*\(g:[A-Za-z_][A-Za-z0-9_#]*\)\*',
              \ '\=add(tags, submatch(1))', 'g')
      endwhile
      let j += 1
    endif
    let text = []
    while j < n && len(text) < 15
      let line = a:lines[j]
      if j > i && (line =~# '\*[^* \t]\+\*' || line =~# '^[=-]\{10,}')
        break
      endif
      if line =~# '^\s*$'
        if !empty(text)
          break
        endif
      elseif line !~# s:tag_line
        call add(text, line)
      endif
      let j += 1
    endwhile
    let desc = join(text, ' ')
    let desc = substitute(desc, '\*[^* \t]\+\*', '', 'g')
    let desc = substitute(desc, '|\([^| \t]\+\)|', '\1', 'g')
    let desc = substitute(desc, '\s\+>$', '', '')
    let desc = substitute(desc, '\s\+', ' ', 'g')
    let desc = substitute(desc, '^\s\+\|\s\+$', '', 'g')
    for key in tags
      let d = substitute(desc, '^[''"]\=' . escape(key, '#') . '[''"]\=\s*', '', '')
      let def = tuner#scan#parse_default(d)
      call add(res, {'key': key, 'description': d,
            \ 'has_default': def[0], 'default': def[1]})
    endfor
    let i = max([i + 1, j])
  endwhile
  return res
endfunction

" Find get(g:, 'name', default) in Vim script lines.
function! tuner#scan#parse_code(lines) abort
  let res = []
  let pat = 'get(\s*g:\s*,\s*[''"]\([A-Za-z_][A-Za-z0-9_#]*\)[''"]\s*,\s*\([^()]\{-}\))'
  for line in a:lines
    if line =~# '^\s*"'
      continue
    endif
    let start = 0
    while 1
      let m = matchlist(line, pat, start)
      if empty(m)
        break
      endif
      let start = matchend(line, pat, start)
      if m[1] =~# '\%(^\|_\)\%(auto\)\=loaded\%(_\|$\)'
        continue
      endif
      let item = {'key': 'g:' . m[1], 'description': '',
            \ 'has_default': 0, 'default': ''}
      try
        let item.default = eval(m[2])
        let item.has_default = 1
      catch
      endtry
      call add(res, item)
    endwhile
  endfor
  return res
endfunction

" ------------------------------------------------------------------ types

let s:bool_words = '\c\<\%(set to [01]\|[01]:\|[01] to\|[01] means\|enable\|disable\|boolean\|true\|false\|non-zero\|nonzero\|toggle\)'

" Guess the type of an option: bool, number, string, choice or expr.
function! tuner#scan#guess_type(opt) abort
  if has_key(a:opt, 'type')
    return a:opt.type
  endif
  if has_key(a:opt, 'choices')
    return 'choice'
  endif
  if a:opt.has_default
    let v = a:opt.default
  elseif exists(a:opt.key)
    let v = eval(a:opt.key)
  else
    return 'expr'
  endif
  if type(v) == type(0)
    return (v == 0 || v == 1) && a:opt.description =~# s:bool_words
          \ ? 'bool' : 'number'
  elseif type(v) == type('')
    return 'string'
  endif
  return 'expr'
endfunction

" ---------------------------------------------------------------- options

function! s:merge(dict, item) abort
  if !has_key(a:dict, a:item.key)
    let a:dict[a:item.key] = copy(a:item)
    return
  endif
  let cur = a:dict[a:item.key]
  if cur.description ==# '' && get(a:item, 'description', '') !=# ''
    let cur.description = a:item.description
  endif
  if !cur.has_default && get(a:item, 'has_default', 0)
    let cur.has_default = 1
    let cur.default = a:item.default
  endif
endfunction

" Options declared with tuner#register() or g:tuner_registry.
function! s:spec(name) abort
  let reg = exists('g:tuner_registry') ? g:tuner_registry : {}
  return get(reg, a:name, get(reg, substitute(a:name, '^vim-\|\.vim$', '', 'g'), {}))
endfunction

function! s:registered(name) abort
  let res = []
  for o in get(s:spec(a:name), 'options', [])
    let item = extend({'description': '', 'has_default': has_key(o, 'default'),
          \ 'default': get(o, 'default', '')}, o)
    let item.key = item.name =~# '^g:' ? item.name : 'g:' . item.name
    call remove(item, 'name')
    " 'choices' may be the name of a function that returns the list.
    if has_key(item, 'choices') && type(item.choices) == type('')
      let item.choices_func = item.choices
      try
        let item.choices = call(item.choices, [])
      catch
        let item.choices = []
      endtry
    endif
    call add(res, item)
  endfor
  return res
endfunction

" All the options of a plugin, sorted by name.
function! tuner#scan#options(plugin) abort
  let opts = {}
  for item in s:registered(a:plugin.name)
    let opts[item.key] = item
  endfor
  for file in glob(a:plugin.path . '/doc/*.txt', 1, 1)
    for item in tuner#scan#parse_doc(readfile(file))
      call s:merge(opts, item)
    endfor
  endfor
  " The French help gives the French descriptions that are not declared.
  for file in glob(a:plugin.path . '/doc/*.frx', 1, 1)
    for item in tuner#scan#parse_doc(readfile(file))
      if has_key(opts, item.key) && get(opts[item.key], 'description_fr', '') ==# ''
        let opts[item.key].description_fr = item.description
      endif
    endfor
  endfor
  let code = glob(a:plugin.path . '/plugin/**/*.vim', 1, 1)
        \ + glob(a:plugin.path . '/autoload/**/*.vim', 1, 1)
  for file in code
    for item in tuner#scan#parse_code(readfile(file))
      call s:merge(opts, item)
    endfor
  endfor
  let res = []
  for key in sort(keys(opts))
    let o = opts[key]
    let o.type = tuner#scan#guess_type(o)
    let o.plugin = a:plugin.name
    call add(res, o)
  endfor
  return res
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
