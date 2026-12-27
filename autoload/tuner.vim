" autoload/tuner.vim - set the options of your plugins and of Vim in a menu
" License: MIT (see LICENSE)
"
" Only features available in Vim 8.0.0000 are used here. Vim 8.0 has no
" popup window: the menu is drawn with ASCII characters in a temporary tab
" page, over a dimmed copy of the current window.

let s:save_cpo = &cpo
set cpo&vim

let s:bufname = '[Tuner]'
let s:st = {}
let s:cache = {}

function! s:opt(name, default) abort
  return get(g:, 'tuner_' . a:name, a:default)
endfunction

" -------------------------------------------------------------- language

function! s:french() abort
  let v = s:opt('french', 0)
  return type(v) == type(0) && v
endfunction

" A text of the menu, in French when g:tuner_french is on. The other
" arguments take the place of the %s and %d of the text.
function! s:t(text, ...) abort
  let text = s:french() ? tuner#french#text(a:text) : a:text
  return a:0 ? call('printf', [text] + a:000) : text
endfunction

" The description of an option or the summary of a plugin. What has no
" French text is shown in English.
function! s:desc(item) abort
  let field = has_key(a:item, 'key') ? 'description' : 'summary'
  if s:french() && get(a:item, field . '_fr', '') !=# ''
    return a:item[field . '_fr']
  endif
  return a:item[field]
endfunction

" ------------------------------------------------------------- public API

" Declare the options of a plugin, for a better menu than the one guessed
" from its help file. See :help tuner-register.
function! tuner#register(plugin, spec) abort
  if !exists('g:tuner_registry')
    let g:tuner_registry = {}
  endif
  let g:tuner_registry[a:plugin] = a:spec
  if has_key(s:cache, a:plugin)
    call remove(s:cache, a:plugin)
  endif
endfunction

function! tuner#complete(lead, line, pos) abort
  let names = ['vim'] + map(tuner#scan#plugins(), 'v:val.name')
  return filter(names, 'stridx(v:val, a:lead) == 0')
endfunction

" ----------------------------------------------------------------- model

function! s:plugins() abort
  let res = [{'name': 'vim', 'path': '', 'manager': 'vim', 'loaded': 1,
        \ 'summary': 'The options of Vim itself.',
        \ 'summary_fr': tuner#french#text('The options of Vim itself.')}]
  for p in tuner#scan#plugins()
    let p.summary = tuner#scan#summary(p)
    let p.summary_fr = tuner#scan#summary(p, 'fr')
    call add(res, p)
  endfor
  return res
endfunction

function! s:options(plugin) abort
  if a:plugin.manager ==# 'vim'
    return tuner#vimopts#list()
  endif
  if !has_key(s:cache, a:plugin.name)
    let s:cache[a:plugin.name] = tuner#scan#options(a:plugin)
  endif
  return s:cache[a:plugin.name]
endfunction

" Will the plugin be loaded the next time Vim starts?
function! s:enabled(plugin) abort
  if a:plugin.manager ==# 'pathogen'
    return index(s:st.vimrc.disabled, a:plugin.name) < 0
  endif
  return a:plugin.manager !=# 'opt' || a:plugin.loaded
endfunction

" [is set, value] of an option, in the window the menu was opened from.
function! s:value(opt) abort
  if a:opt.key =~# '^&'
    let name = a:opt.key[1 :]
    if has_key(s:st.options, name)
      return [1, s:st.options[name]]
    endif
    return [1, gettabwinvar(s:st.orig_tab, s:st.orig_winnr, a:opt.key)]
  endif
  if exists(a:opt.key)
    return [1, eval(a:opt.key)]
  endif
  return [0, a:opt.has_default ? a:opt.default : '']
endfunction

function! s:repr(opt, value) abort
  if a:opt.type ==# 'bool'
    return a:value ? 'on' : 'off'
  elseif type(a:value) == type('') && a:opt.key =~# '^&'
    return a:value ==# '' ? '""' : a:value
  endif
  return string(a:value)
endfunction

function! s:short(key) abort
  return substitute(a:key, '^g:\|^&', '', '')
endfunction

" ------------------------------------------------------------ text helpers

" Split {str} after {n} screen cells: [head, tail]. A wide character that
" does not fit is replaced by spaces so that columns stay aligned.
function! s:split_at(str, n) abort
  if a:str !~# '[^\x20-\x7e]'
    return [strpart(a:str, 0, a:n), strpart(a:str, a:n)]
  endif
  let head = ''
  let width = 0
  let chars = split(a:str, '\zs')
  let i = 0
  while i < len(chars)
    let cw = strdisplaywidth(chars[i], width)
    if width + cw > a:n
      break
    endif
    let head .= chars[i]
    let width += cw
    let i += 1
  endwhile
  let tail = join(chars[i :], '')
  if width < a:n && i < len(chars)
    let cw = strdisplaywidth(chars[i], width)
    let tail = repeat(' ', width + cw - a:n) . join(chars[i + 1 :], '')
  endif
  return [head, tail]
endfunction

" {str} cut or padded with spaces to exactly {n} screen cells.
function! s:fit(str, n) abort
  let head = s:split_at(a:str, a:n)[0]
  return head . repeat(' ', a:n - strdisplaywidth(head))
endfunction

" {str} cut to {n} cells, ending with '..' when it was too long.
function! s:cut(str, n) abort
  if strdisplaywidth(a:str) <= a:n
    return a:str
  endif
  return s:split_at(a:str, a:n - 2)[0] . '..'
endfunction

" Wrap {text} into exactly {n} lines of at most {width} cells.
function! s:wrap(text, width, n) abort
  let lines = []
  let rest = a:text
  while len(lines) < a:n
    if strdisplaywidth(rest) <= a:width
      call add(lines, rest)
      let rest = ''
      continue
    endif
    let head = s:split_at(rest, a:width)[0]
    let cut = match(head, '.*\zs\s')
    if cut > 0
      let head = strpart(head, 0, cut)
    endif
    if len(lines) == a:n - 1
      let head = s:cut(rest, a:width)
    endif
    call add(lines, head)
    let rest = substitute(strpart(rest, strlen(head)), '^\s\+', '', '')
  endwhile
  return lines
endfunction

" A border line: +- left ------ right -+
function! s:border(left, right, w) abort
  let left = a:left
  let right = a:right
  if strlen(left) + strlen(right) > a:w - 4
    let right = ''
  endif
  if strlen(left) > a:w - 4
    let left = strpart(left, 0, a:w - 4)
  endif
  return '+-' . left . repeat('-', a:w - 4 - strlen(left) - strlen(right))
        \ . right . '-+'
endfunction

" ------------------------------------------------------------------ window
"
" The menu opens a temporary tab page (no tab line, no status line) and
" draws a box in the middle of it. Closing the menu wipes the tab page and
" restores the options changed for that.

function! s:highlights() abort
  highlight default link TunerBackground Comment
  highlight default link TunerBorder     Normal
  highlight default link TunerTitle      Title
  highlight default link TunerLevel      Search
  highlight default link TunerFilter     Question
  highlight default link TunerSelected   Visual
  highlight default link TunerOn         Type
  highlight default link TunerOff        Comment
  highlight default link TunerCount      Number
  highlight default link TunerSummary    Comment
  highlight default link TunerDots       Comment
  highlight default link TunerSaved      WarningMsg
  highlight default link TunerValue      Constant
  highlight default link TunerDefault    Comment
  highlight default link TunerDetail     Comment
  highlight default link TunerMessage    WarningMsg
  highlight default link TunerHint       Comment
  highlight default TunerCursor term=reverse cterm=reverse gui=reverse
  " Over code with its syntax colors (preview), the inside of the box hides
  " them: the colors of Normal, given explicitly (a link would not do).
  let cmd = 'highlight TunerBox'
  for [mode, key] in [['gui', 'guifg'], ['gui', 'guibg'], ['cterm', 'ctermfg'], ['cterm', 'ctermbg']]
    let v = synIDattr(synIDtrans(hlID('Normal')), key =~# 'fg$' ? 'fg#' : 'bg#', mode)
    let cmd .= ' ' . key . '=' . (v ==# '' || v ==# '-1' ? 'NONE' : v)
  endfor
  execute cmd . ' gui=NONE cterm=NONE term=NONE'
endfunction

function! s:background() abort
  if !s:opt('background', 1)
    return []
  endif
  let first = line('w0')
  let lines = getline(first, first + &lines)
  let ts = repeat(' ', &tabstop)
  return map(lines, 'substitute(v:val, "\t", ts, "g")')
endfunction

let s:saved_options = ['showtabline', 'laststatus', 'ruler', 'showcmd']

function! s:open_window() abort
  let s:st.syntax = &syntax
  let s:st.syntax_shown = 0
  let s:st.options = {}
  for name in s:saved_options
    let s:st.options[name] = eval('&' . name)
  endfor
  noautocmd keepalt tabnew
  set showtabline=0 laststatus=0 noruler noshowcmd
  if !has('gui_running')
    let s:st.t_ve = &t_ve
    let &t_ve = ''
  endif
  setlocal buftype=nofile bufhidden=wipe noswapfile nobuflisted
  setlocal nowrap nonumber nolist nospell nofoldenable
  setlocal nocursorline nocursorcolumn foldcolumn=0 nomodifiable
  if exists('+relativenumber')
    setlocal norelativenumber
  endif
  if exists('+colorcolumn')
    setlocal colorcolumn=
  endif
  if exists('+signcolumn')
    setlocal signcolumn=no
  endif
  if exists('+conceallevel')
    setlocal conceallevel=0
  endif
  silent! execute 'file ' . fnameescape(s:bufname)
  setlocal filetype=tuner
  syntax clear
  let s:st.bufnr = bufnr('%')
endfunction

function! s:close_window() abort
  if has_key(s:st, 'bufnr') && bufexists(s:st.bufnr)
    execute 'noautocmd silent! bwipeout! ' . s:st.bufnr
  endif
  call win_gotoid(s:st.orig_win)
  for [name, value] in items(get(s:st, 'options', {}))
    execute 'let &' . name . ' = value'
  endfor
  if has_key(s:st, 't_ve')
    let &t_ve = s:st.t_ve
  endif
  silent! execute s:st.winrest
  redraw
  echo ''
endfunction

function! s:geometry() abort
  let sl = &lines - &cmdheight
  let cols = &columns
  let w = cols < 44 ? cols : min([cols - 4, max([70, cols * 3 / 4])])
  let rows = max([3, min([s:opt('height', 12), sl - 9])])
  return {'sl': sl, 'w': w, 'rows': rows,
        \ 'top': max([0, (sl - rows - 9) / 2]), 'left': max([0, (cols - w) / 2])}
endfunction

" ------------------------------------------------------------------ items

function! s:matches(item) abort
  if s:st.filter ==# ''
    return 1
  endif
  let hay = tolower(s:name(a:item) . ' ' . s:desc(a:item))
  return stridx(hay, tolower(s:st.filter)) >= 0
endfunction

function! s:name(item) abort
  return has_key(a:item, 'key') ? s:short(a:item.key) : a:item.name
endfunction

function! s:plugin_named(name) abort
  for p in s:st.plugins
    if p.name ==# a:name
      return p
    endif
  endfor
  return {}
endfunction

" Items whose name starts with the filter first, then the others.
function! s:rank(items) abort
  let f = tolower(s:st.filter)
  return filter(copy(a:items), 'stridx(tolower(s:name(v:val)), f) == 0')
        \ + filter(copy(a:items), 'stridx(tolower(s:name(v:val)), f) != 0')
endfunction

" The items that match the filter. In the list of plugins, the filter also
" looks for the options of every plugin, by name: they come after the
" plugins, and can be changed from there.
function! s:refresh_items() abort
  let st = s:st
  if st.level ==# 'options'
    let st.items = s:rank(filter(copy(s:options(st.plugin)), 's:matches(v:val)'))
  elseif st.filter ==# ''
    let st.items = copy(st.plugins)
  else
    let f = tolower(st.filter)
    let opts = []
    for p in st.plugins
      let opts += filter(copy(s:options(p)), 'stridx(tolower(s:short(v:val.key)), f) >= 0')
    endfor
    let st.items = s:rank(filter(copy(st.plugins), 's:matches(v:val)')) + s:rank(opts)
  endif
  let st.sel = max([0, min([st.sel, len(st.items) - 1])])
endfunction

" One row of the list: [text, [[group, byte start, byte len], ...]]
function! s:row(item, width) abort
  if has_key(a:item, 'choice')
    " In the list of the choices of an option.
    let cur = a:item.current
    let text = (cur ? '(*) ' : '( ) ') . s:repr(a:item.opt, a:item.choice)
    return [text, [[cur ? 'TunerOn' : 'TunerOff', 0, 3],
          \ [cur ? 'TunerValue' : 'TunerDefault', 4, strlen(text) - 4]]]
  endif
  if !has_key(a:item, 'key')
    let on = s:enabled(a:item)
    let state = on ? '[x]' : '[ ]'
    let n = a:item.manager ==# 'vim' || has_key(s:cache, a:item.name)
          \ ? len(s:options(a:item)) : -1
    let name = s:fit(s:cut(a:item.name, 22), 22)
    let num = n < 0 ? '   ' : printf('%3d', n)
    let text = state . ' ' . name . ' ' . num . '  ' . s:desc(a:item)
    return [text, [[on ? 'TunerOn' : 'TunerOff', 0, 3],
          \ ['TunerCount', 27, 3], ['TunerSummary', 32, strlen(text) - 32]]]
  endif
  let [set, value] = s:value(a:item)
  let saved = has_key(s:st.vimrc.settings, a:item.key)
  " In the list of plugins, an option found by the filter: 'plugin: name'
  let prefix = s:st.level ==# 'plugins' ? a:item.plugin . ': ' : ''
  let namew = min([34 + strlen(prefix), a:width / 2 + 8])
  let name = s:cut(prefix . s:short(a:item.key), namew - 1)
  let dots = ' ' . repeat('.', namew - strdisplaywidth(name) - 1) . ' '
  let val = set || a:item.has_default ? s:repr(a:item, value) : s:t('(not set)')
  let text = (saved ? '*' : ' ') . ' ' . name . dots . val
  let vstart = 2 + strlen(name) + strlen(dots)
  let default = !saved && (!set || (a:item.has_default
        \ && type(value) == type(a:item.default) && value ==# a:item.default))
  return [text, [['TunerSaved', 0, saved], ['TunerSummary', 2, min([strlen(prefix), strlen(name)])],
        \ ['TunerDots', 2 + strlen(name), strlen(dots)],
        \ [default ? 'TunerDefault' : 'TunerValue', vstart, strlen(text) - vstart]]]
endfunction

" The three lines of details about the selected item.
function! s:details(width) abort
  let st = s:st
  if empty(st.items)
    return [st.filter ==# '' ? '' : s:t('Nothing matches "%s".', st.filter), '', '']
  endif
  let item = st.items[st.sel]
  if has_key(item, 'choice')
    let opt = item.opt
    let desc = s:desc(opt) ==# '' ? s:t('(no description)') : s:desc(opt)
    return s:wrap(desc, a:width, 2) + [s:cut((opt.key =~# '^&' ? 'set ' . s:short(opt.key)
          \ : opt.key) . (opt.has_default ? s:t('   default: ') . s:repr(opt, opt.default) : ''), a:width)]
  endif
  if !has_key(item, 'key')
    if item.manager ==# 'vim'
      return [s:t('The options of Vim itself, saved as "set" lines.'), '', '']
    endif
    let where = s:t({'pathogen': 'Pathogen bundle', 'pack': 'Vim package (start)',
          \ 'opt': 'Vim package (opt)', 'rtp': 'in ''runtimepath'''}[item.manager])
    let state = s:t(s:enabled(item) ? 'enabled' : 'disabled')
    if s:enabled(item) != item.loaded
      let state .= s:t(item.loaded ? ' when Vim restarts (now loaded)'
            \ : ' when Vim restarts (now not loaded)')
    endif
    return [s:cut(s:desc(item) ==# '' ? s:t('(no help file)') : s:desc(item), a:width),
          \ s:cut(fnamemodify(item.path, ':~'), a:width),
          \ s:cut(where . ', ' . state, a:width)]
  endif
  let desc = s:desc(item) ==# '' ? s:t('(no description)') : s:desc(item)
  let lines = s:wrap(desc, a:width, 2)
  let info = (item.key =~# '^&' ? 'set ' . s:short(item.key) : item.key)
        \ . s:t('   type: ') . item.type
  if item.has_default
    let info .= s:t('   default: ') . s:repr(item, item.default)
  endif
  if has_key(item, 'choices')
    let info .= s:t('   choices: ') . join(map(copy(item.choices), 's:repr(item, v:val)'), ' ')
  endif
  return lines + [s:cut(info, a:width)]
endfunction

function! s:hints() abort
  let item = empty(s:st.items) ? {} : s:st.items[s:st.sel]
  if s:st.filtering
    return s:t(' <CR> done  <Esc> clear ')
  elseif s:st.level ==# 'choices' && get(s:st.items[0].opt, 'preview', 0)
    return s:t(' <Up>/<Down> move  <CR> apply  <Esc> back ')
  elseif s:st.level ==# 'choices'
    return s:t(' <Up>/<Down> move  <CR> choose  <Esc> cancel ')
  elseif s:st.level ==# 'plugins' && has_key(item, 'key')
    return s:t(' <Space> toggle  +/- change  <CR> go to  r reset  ? help ')
  elseif s:st.level ==# 'plugins'
    return s:t(' <CR> open  <Space> on/off  ? help  / filter  q quit ')
  endif
  return s:t(' <Space> toggle  +/- change  <CR> edit  r reset  ? help  h back ')
endfunction

" ----------------------------------------------------------------- render

" Add highlight {group} at [[lnum, col, len], ...], 8 positions per call
" (the maximum of matchaddpos() in Vim 8.0).
function! s:hl(group, positions, priority) abort
  let pos = filter(copy(a:positions), 'len(v:val) == 1 || v:val[2] > 0')
  let i = 0
  while i < len(pos)
    call matchaddpos(a:group, pos[i : i + 7], a:priority)
    let i += 8
  endwhile
endfunction

function! s:render() abort
  let st = s:st
  call s:highlights()
  let g = s:geometry()
  let inner = g.w - 4
  if st.sel < st.offset
    let st.offset = st.sel
  elseif st.sel >= st.offset + g.rows
    let st.offset = st.sel - g.rows + 1
  endif
  let st.offset = max([0, min([st.offset, len(st.items) - g.rows])])

  " Build the box. hls: [group, box line, byte col, len]
  let title = st.level ==# 'plugins' ? ' Tuner '
        \ : st.level ==# 'choices' ? ' Tuner: ' . s:short(st.items[0].opt.key) . ' '
        \ : ' Tuner: ' . st.plugin.name . ' '
  let level = s:t(st.level ==# 'plugins' ? ' PLUGINS '
        \ : st.level ==# 'choices' ? ' CHOICES ' : ' OPTIONS ')
  let box = [s:border(title, level, g.w)]
  let hls = [['TunerTitle', 0, 2, strlen(title)],
        \ ['TunerLevel', 0, g.w - 2 - strlen(level), strlen(level)]]

  if st.level ==# 'choices'
    let ftext = s:t('Choose a value for %s:', st.items[0].opt.key)
    call add(box, '| ' . s:fit(ftext, inner) . ' |')
    call add(hls, ['TunerHint', 1, 2, strlen(ftext)])
  elseif st.filtering || st.filter !=# ''
    let ftext = '/ ' . st.filter
    call add(box, '| ' . s:fit(ftext, inner) . ' |')
    call add(hls, ['TunerFilter', 1, 2, 1])
  else
    let ftext = s:t('/ to filter')
    call add(box, '| ' . s:fit(ftext, inner) . ' |')
    call add(hls, ['TunerHint', 1, 2, strlen(ftext)])
  endif
  call add(box, '+' . repeat('-', g.w - 2) . '+')

  for i in range(g.rows)
    let idx = st.offset + i
    let text = ''
    if idx < len(st.items)
      let [text, parts] = s:row(st.items[idx], inner)
      let text = s:fit(text, inner)
      for [group, start, len] in parts
        call add(hls, [group, len(box), 2 + start, min([len, strlen(text) - start])])
      endfor
      if idx == st.sel
        call add(hls, ['TunerSelected', len(box), 1, strlen(text) + 2])
      endif
    endif
    call add(box, '| ' . s:fit(text, inner) . ' |')
  endfor
  call add(box, '+' . repeat('-', g.w - 2) . '+')
  for line in s:details(inner)
    call add(hls, ['TunerDetail', len(box), 2, strlen(s:fit(line, inner))])
    call add(box, '| ' . s:fit(line, inner) . ' |')
  endfor

  if st.message !=# ''
    let left = ' ' . s:cut(st.message, g.w - 8) . ' '
    call add(box, s:border(left, '', g.w))
    call add(hls, ['TunerMessage', len(box) - 1, 2, strlen(left)])
  else
    let left = ' ' . (empty(st.items) ? 0 : st.sel + 1) . '/' . len(st.items) . ' '
    let hints = s:hints()
    if strlen(left) + strlen(hints) + 4 > g.w
      let hints = s:t(' ? help  q quit ')
    endif
    call add(box, s:border(left, hints, g.w))
  endif

  " Draw the box over the background.
  let lines = st.bg[0 : g.sl - 1]
  while len(lines) < g.sl
    call add(lines, '')
  endwhile
  let cols = []
  for i in range(len(box))
    let row = g.top + i
    if row >= g.sl
      break
    endif
    let [head, tail] = s:split_at(lines[row], g.left + g.w)
    let left = s:fit(head, g.left)
    let lines[row] = left . box[i] . s:split_at(tail, 0)[1]
    call add(cols, strlen(left) + 1)
  endfor
  setlocal modifiable
  call setline(1, lines)
  silent! execute (len(lines) + 1) . ',$delete _'
  setlocal nomodifiable

  " Highlights.
  call clearmatches()
  let bg = []
  let border = []
  for lnum in range(1, len(lines))
    let i = lnum - 1 - g.top
    if i >= 0 && i < len(cols)
      call add(bg, [lnum, 1, cols[i] - 1])
      call add(bg, [lnum, cols[i] + strlen(box[i]), 9999])
      if box[i] =~# '^+'
        call add(border, [lnum, cols[i], strlen(box[i])])
      else
        call add(border, [lnum, cols[i], 1])
        call add(border, [lnum, cols[i] + strlen(box[i]) - 1, 1])
      endif
    elseif lines[lnum - 1] !=# ''
      call add(bg, [lnum])
    endif
  endfor
  " Choosing the value of an option declared with 'preview' (a color theme):
  " the code keeps its syntax colors, to show the change.
  let preview = st.level ==# 'choices' && get(st.items[0].opt, 'preview', 0)
  if preview != st.syntax_shown
    let st.syntax_shown = preview
    if preview && st.syntax !=# '' && exists('g:syntax_on')
      let &l:syntax = st.syntax
    else
      setlocal syntax=OFF
    endif
  endif
  if preview
    let inside = []
    for i in range(len(cols))
      call add(inside, [g.top + i + 1, cols[i], strlen(box[i])])
    endfor
    call s:hl('TunerBox', inside, 9)
  else
    call s:hl('TunerBackground', bg, 10)
  endif
  call s:hl('TunerBorder', border, 10)
  let prio = {'TunerSelected': 13}
  for [group, i, col, len] in hls
    if i < len(cols)
      call s:hl(group, [[g.top + i + 1, cols[i] + col, len]], get(prio, group, 12))
    endif
  endfor
  if st.filtering && len(cols) > 1
    let col = cols[1] + 4 + strlen(st.filter)
    call s:hl('TunerCursor', [[g.top + 2, col, 1]], 14)
    call cursor(g.top + 2, col)
  elseif len(cols) > 3 + st.sel - st.offset
    call cursor(g.top + 4 + st.sel - st.offset, cols[0] + 2)
  endif
  redraw
endfunction

" ---------------------------------------------------------------- actions

function! s:save() abort
  let err = tuner#vimrc#write(s:st.vimrc.settings, s:st.vimrc.disabled)
  if err !=# ''
    let s:st.message = s:t('Error: %s', err)
    return 0
  endif
  return 1
endfunction

" Set an option (in the current Vim and in the vimrc).
function! s:apply(opt, value) abort
  let st = s:st
  try
    if a:opt.key =~# '^&'
      let name = a:opt.key[1 :]
      if has_key(st.options, name)
        let st.options[name] = a:value
      else
        call settabwinvar(st.orig_tab, st.orig_winnr, a:opt.key, a:value)
        execute 'let &g:' . name . ' = a:value'
      endif
    else
      execute 'let ' . a:opt.key . ' = a:value'
    endif
  catch
    let st.message = s:t('Error: %s', substitute(v:exception, '^Vim\%((\a\+)\)\=:', '', ''))
    return
  endtry
  if !get(a:opt, 'save', 1)
    " The plugin keeps the value itself (in on_change).
    if has_key(st.vimrc.settings, a:opt.key)
      call remove(st.vimrc.settings, a:opt.key)
      call s:save()
    endif
    let st.message = s:t('Set %s = %s', s:short(a:opt.key), s:repr(a:opt, a:value))
    call s:changed(a:opt, a:value)
    return
  endif
  let line = tuner#vimrc#line(a:opt.key, a:value, a:opt.type)
  let st.vimrc.settings[a:opt.key] = line
  if s:save()
    let st.message = s:t('Saved: %s', line)
  endif
  call s:changed(a:opt, a:value)
endfunction

" Call the on_change function of a registered option. What it returns, if
" it is a non-empty string, is shown as the message.
function! s:changed(opt, value) abort
  if get(a:opt, 'on_change', '') ==# ''
    return
  endif
  try
    let msg = call(a:opt.on_change, [a:opt.key, a:value])
    if type(msg) == type('') && msg !=# ''
      let s:st.message = msg
    endif
  catch
    let s:st.message = s:t('Error: %s', substitute(v:exception, '^Vim\%((\a\+)\)\=:', '', ''))
  endtry
endfunction

function! s:reset(opt) abort
  let st = s:st
  if has_key(st.vimrc.settings, a:opt.key)
    call remove(st.vimrc.settings, a:opt.key)
  endif
  try
    if a:opt.has_default
      if a:opt.key =~# '^&'
        let name = a:opt.key[1 :]
        if has_key(st.options, name)
          let st.options[name] = a:opt.default
        else
          call settabwinvar(st.orig_tab, st.orig_winnr, a:opt.key, a:opt.default)
          execute 'let &g:' . name . ' = a:opt.default'
        endif
      else
        execute 'let ' . a:opt.key . ' = a:opt.default'
      endif
    elseif a:opt.key =~# '^g:' && exists(a:opt.key)
      execute 'unlet ' . a:opt.key
    endif
  catch
  endtry
  if s:save()
    let st.message = s:t('Reset %s to its default value', s:short(a:opt.key))
  endif
  call s:changed(a:opt, a:opt.has_default ? a:opt.default : '')
endfunction

function! s:step(opt, delta) abort
  let [set, value] = s:value(a:opt)
  if a:opt.type ==# 'bool'
    call s:apply(a:opt, value ? 0 : 1)
  elseif a:opt.type ==# 'number'
    call s:apply(a:opt, (type(value) == type(0) ? value : 0) + a:delta)
  elseif a:opt.type ==# 'choice'
    let choices = a:opt.choices
    let i = index(choices, value)
    let i = i < 0 ? 0 : (i + a:delta + len(choices)) % len(choices)
    call s:apply(a:opt, choices[i])
  else
    call s:edit(a:opt)
  endif
endfunction

" Ask for a new value on the command line.
function! s:edit(opt) abort
  let st = s:st
  if a:opt.type ==# 'choice' && !empty(get(a:opt, 'choices', []))
    return s:choose(a:opt)
  elseif a:opt.type ==# 'bool' || a:opt.type ==# 'choice'
    return s:step(a:opt, 1)
  endif
  let [set, value] = s:value(a:opt)
  let start = a:opt.type ==# 'expr' ? (set ? string(value) : '')
        \ : (type(value) == type('') ? value : string(value))
  let hint = s:t({'number': 'a number', 'string': 'text, no quotes',
        \ 'expr': 'a Vim expression, e.g. [1, 2] or ''text'''}[a:opt.type])
  if has_key(st, 't_ve')
    let &t_ve = st.t_ve
  endif
  try
    let answer = inputdialog(s:short(a:opt.key) . ' (' . hint . '): ', start, "\n")
  finally
    if has_key(st, 't_ve')
      let &t_ve = ''
    endif
  endtry
  if answer ==# "\n"
    let st.message = s:t('Cancelled')
    return
  endif
  if a:opt.type ==# 'number'
    if answer !~# '^\s*-\=\d\+\s*$'
      let st.message = s:t('Error: "%s" is not a number', answer)
      return
    endif
    call s:apply(a:opt, str2nr(answer))
  elseif a:opt.type ==# 'string'
    call s:apply(a:opt, answer)
  else
    try
      let v = eval(answer)
    catch
      let st.message = s:t('Error: invalid expression: %s', answer)
      return
    endtry
    call s:apply(a:opt, v)
  endif
endfunction

" Show every choice of an option in the box: move with the arrows (or j k),
" <CR> chooses, <Esc> (or q, h) goes back without a change.
function! s:choose(opt) abort
  let st = s:st
  let saved = {}
  for k in ['level', 'items', 'sel', 'offset', 'filter', 'filtering']
    let saved[k] = st[k]
  endfor
  if has_key(a:opt, 'choices_func')
    " Choices given by a function: they may have changed (a new theme).
    try
      let a:opt.choices = call(a:opt.choices_func, [])
    catch
    endtry
  endif
  let [set, value] = s:value(a:opt)
  let st.items = []
  for c in a:opt.choices
    call add(st.items, {'choice': c, 'opt': a:opt,
          \ 'current': type(c) == type(value) && c ==# value})
  endfor
  let st.level = 'choices'
  let st.filter = ''
  let st.filtering = 0
  let st.offset = 0
  let current = filter(range(len(st.items)), 'st.items[v:val].current')
  let st.sel = empty(current) ? 0 : current[0]
  let chosen = []
  let applied = 0
  while 1
    call s:render()
    try
      let c = getchar()
    catch /^Vim:Interrupt$/
      break
    endtry
    let key = type(c) == type(0) ? nr2char(c) : c
    let st.message = ''
    if has_key(s:down, key)
      let st.sel = min([st.sel + 1, len(st.items) - 1])
    elseif has_key(s:up, key)
      let st.sel = max([st.sel - 1, 0])
    elseif key ==# 'g' || key ==# "\<Home>"
      let st.sel = 0
    elseif key ==# 'G' || key ==# "\<End>"
      let st.sel = len(st.items) - 1
    elseif key ==# "\<C-d>" || key ==# "\<PageDown>"
      let st.sel = min([st.sel + s:geometry().rows, len(st.items) - 1])
    elseif key ==# "\<C-u>" || key ==# "\<PageUp>"
      let st.sel = max([st.sel - s:geometry().rows, 0])
    elseif key ==# "\<CR>" || key ==# ' ' || key ==# 'l' || key ==# "\<Right>"
      let chosen = [st.items[st.sel].choice]
      if get(a:opt, 'preview', 0)
        " Apply it and stay in the list, to try the next one.
        call s:apply(a:opt, chosen[0])
        let applied = 1
        for item in st.items
          let item.current = type(item.choice) == type(chosen[0]) && item.choice ==# chosen[0]
        endfor
        continue
      endif
      break
    elseif key ==# "\<Esc>" || key ==# 'q' || key ==# "\<C-c>" || key ==# 'h'
          \ || key ==# "\<Left>" || key ==# "\<BS>"
      break
    endif
  endwhile
  for [k, v] in items(saved)
    let st[k] = v
  endfor
  call s:refresh_items()
  if applied
    " Already applied in the list.
  elseif empty(chosen)
    let st.message = s:t('Cancelled')
  else
    call s:apply(a:opt, chosen[0])
  endif
endfunction

function! s:toggle_plugin(plugin) abort
  let st = s:st
  let m = a:plugin.manager
  if m ==# 'vim'
    let st.message = s:t('Vim itself cannot be disabled')
  elseif m ==# 'pack'
    let st.message = s:t('Vim package: move it to pack/*/opt/ to disable it')
  elseif m ==# 'opt'
    let st.message = s:t('Optional package: load it with :packadd %s', a:plugin.name)
  elseif m ==# 'rtp'
    let st.message = s:t('Loaded by another plugin manager: disable it there')
  elseif !st.vimrc.pathogen
    let st.message = s:t('No "execute pathogen#infect()" line in %s', tuner#vimrc#path())
  else
    let i = index(st.vimrc.disabled, a:plugin.name)
    if i < 0
      call add(st.vimrc.disabled, a:plugin.name)
    else
      call remove(st.vimrc.disabled, i)
    endif
    if s:save()
      let st.message = s:t(i < 0 ? '%s will be disabled when Vim restarts'
            \ : '%s will be enabled when Vim restarts', a:plugin.name)
    endif
  endif
endfunction

function! s:reset_plugin(plugin) abort
  let st = s:st
  let saved = filter(copy(s:options(a:plugin)), 'has_key(st.vimrc.settings, v:val.key)')
  if empty(saved)
    let st.message = s:t('%s has no saved setting', a:plugin.name)
    return
  endif
  let st.message = s:t('Reset the %d saved settings of %s? (y/n)', len(saved), a:plugin.name)
  call s:render()
  let c = getchar()
  let st.message = ''
  if type(c) == type(0) && (nr2char(c) ==? 'y' || s:french() && nr2char(c) ==? 'o')
    for opt in saved
      call s:reset(opt)
    endfor
    let st.message = s:t('Reset %d settings of %s', len(saved), a:plugin.name)
  endif
endfunction

" The help for the selected item: {'tag': ..., 'docs': [help files]}, or {}.
function! s:help_tag(item) abort
  if has_key(a:item, 'key')
    if a:item.key =~# '^&'
      return {'tag': "'" . a:item.key[1 :] . "'", 'docs': []}
    endif
    let plugin = s:plugin_named(a:item.plugin)
    return {'tag': a:item.key, 'docs': glob(get(plugin, 'path', '') . '/doc/*.txt', 1, 1)}
  elseif a:item.manager ==# 'vim'
    return {'tag': 'options', 'docs': []}
  endif
  let docs = glob(a:item.path . '/doc/*.txt', 1, 1)
  return empty(docs) ? {} : {'tag': fnamemodify(docs[0], ':t'), 'docs': docs}
endfunction

" Run :help {tag}: 1 when it was found. Vim 8.0 finds nothing in some short
" tags files, and leaves an empty help window: close it.
function! s:help(tag) abort
  let wins = winnr('$')
  try
    execute 'help ' . escape(a:tag, ' ')
    return 1
  catch
    if winnr('$') > wins && &buftype ==# 'help' && expand('%') ==# ''
      close
    endif
  endtry
  return 0
endfunction

" Open the help: the French one of the plugin (doc/*.frx) with
" g:tuner_french, else the English one, whatever 'helplang' is. When the
" help tags of the plugin were not generated (or the plugin is disabled),
" show its help file at the tag instead.
function! s:open_help(help) abort
  let docs = {'en': a:help.docs, 'fr': map(copy(a:help.docs), 'fnamemodify(v:val, ":r") . ".frx"')}
  let langs = empty(a:help.docs) ? [] : s:french() ? ['fr', 'en'] : ['en']
  let pat = '\V*' . escape(a:help.tag, '\') . '*'
  for lang in langs
    if s:help(a:help.tag . '@' . lang)
      return
    endif
    for file in filter(docs[lang], 'filereadable(v:val)')
      let lnum = match(readfile(file), pat)
      if lnum >= 0
        execute 'silent keepalt split ' . fnameescape(file)
        setlocal filetype=help readonly nomodifiable nobuflisted
        execute 'normal! ' . (lnum + 1) . 'Gzt'
        return
      endif
    endfor
  endfor
  if s:help(a:help.tag)
    return
  endif
  echohl ErrorMsg
  echomsg s:t('Tuner: no help for %s', a:help.tag)
  echohl None
endfunction

" Show the options of {plugin}, with the option {key} selected if given.
function! s:enter(plugin, ...) abort
  let st = s:st
  let st.plugin_sel = st.sel
  let st.plugin_filter = st.filter
  let st.level = 'options'
  let st.plugin = a:plugin
  let st.filter = ''
  let st.sel = 0
  let st.offset = 0
  call s:refresh_items()
  if a:0
    let keys = map(copy(st.items), 'v:val.key')
    let st.sel = max([0, index(keys, a:1)])
  endif
endfunction

" Back to the list of plugins, as it was (filter included).
function! s:back() abort
  let st = s:st
  let st.level = 'plugins'
  let st.filter = get(st, 'plugin_filter', '')
  let st.sel = get(st, 'plugin_sel', 0)
  call s:refresh_items()
endfunction

" -------------------------------------------------------------- main loop

let s:down = {"j": 1, "\<Down>": 1, "\<C-n>": 1, "\<C-j>": 1}
let s:up = {"k": 1, "\<Up>": 1, "\<C-p>": 1, "\<C-k>": 1}

" Read keys until the user quits. Return the help to open, or {}.
function! s:loop() abort
  let st = s:st
  while 1
    call s:render()
    try
      let c = getchar()
    catch /^Vim:Interrupt$/
      return {}
    endtry
    let key = type(c) == type(0) ? nr2char(c) : c
    let st.message = ''
    let item = empty(st.items) ? {} : st.items[st.sel]

    if st.filtering
      if key ==# "\<CR>"
        let st.filtering = 0
      elseif key ==# "\<Esc>" || key ==# "\<C-c>"
        let st.filtering = 0
        let st.filter = ''
      elseif key ==# "\<BS>" || key ==# "\<C-h>"
        let st.filter = substitute(st.filter, '.$', '', '')
      elseif key ==# "\<C-u>"
        let st.filter = ''
      elseif has_key(s:down, key) && key !=# 'j'
        let st.sel = min([st.sel + 1, len(st.items) - 1])
        continue
      elseif has_key(s:up, key) && key !=# 'k'
        let st.sel = max([st.sel - 1, 0])
        continue
      elseif type(c) == type(0) && c >= 32 && c != 127
        let st.filter .= key
      endif
      let st.sel = 0
      call s:refresh_items()
      continue
    endif

    if key ==# 'q' || key ==# "\<C-c>"
      return {}
    elseif key ==# "\<Esc>"
      if st.filter !=# ''
        let st.filter = ''
        call s:refresh_items()
      elseif st.level ==# 'options'
        call s:back()
      else
        return {}
      endif
    elseif has_key(s:down, key)
      let st.sel = min([st.sel + 1, len(st.items) - 1])
    elseif has_key(s:up, key)
      let st.sel = max([st.sel - 1, 0])
    elseif key ==# 'g' || key ==# "\<Home>"
      let st.sel = 0
    elseif key ==# 'G' || key ==# "\<End>"
      let st.sel = max([0, len(st.items) - 1])
    elseif key ==# "\<C-d>" || key ==# "\<PageDown>"
      let st.sel = min([st.sel + s:geometry().rows, len(st.items) - 1])
    elseif key ==# "\<C-u>" || key ==# "\<PageUp>"
      let st.sel = max([st.sel - s:geometry().rows, 0])
    elseif key ==# '/'
      let st.filtering = 1
    elseif key ==# '?' && !empty(item)
      let help = s:help_tag(item)
      if empty(help)
        let st.message = s:t('No help file for %s', item.name)
      else
        return help
      endif
    elseif st.level ==# 'plugins' && has_key(item, 'key')
      " An option found by the filter in the list of plugins.
      if key ==# "\<CR>" || key ==# 'l' || key ==# "\<Right>"
        call s:enter(s:plugin_named(item.plugin), item.key)
      elseif key ==# ' ' || key ==# '+' || key ==# '='
        call s:step(item, 1)
      elseif key ==# '-'
        call s:step(item, -1)
      elseif key ==# 'e'
        call s:edit(item)
      elseif key ==# 'r'
        call s:reset(item)
      endif
    elseif st.level ==# 'plugins'
      if empty(item)
        continue
      elseif key ==# "\<CR>" || key ==# 'l' || key ==# "\<Right>"
        call s:enter(item)
      elseif key ==# ' '
        call s:toggle_plugin(item)
      elseif key ==# 'r'
        call s:reset_plugin(item)
      endif
    else
      if key ==# 'h' || key ==# "\<Left>" || key ==# "\<BS>" || key ==# "\<C-h>"
        call s:back()
      elseif empty(item)
        continue
      elseif key ==# ' '
        call s:step(item, 1)
      elseif key ==# '+' || key ==# '='
        call s:step(item, 1)
      elseif key ==# '-'
        call s:step(item, -1)
      elseif key ==# "\<CR>" || key ==# 'e'
        call s:edit(item)
      elseif key ==# 'r'
        call s:reset(item)
      endif
    endif
  endwhile
endfunction

" ------------------------------------------------------------------- open

" Open the menu. {name} is a plugin to open directly, or ''.
function! tuner#open(name) abort
  if getcmdwintype() !=# ''
    echohl ErrorMsg | echo s:t('Tuner: not available in the command-line window') | echohl None
    return
  endif
  let s:st = {
        \ 'level': 'plugins', 'filter': '', 'filtering': 0, 'message': '',
        \ 'sel': 0, 'offset': 0, 'items': [],
        \ 'orig_win': win_getid(), 'orig_tab': tabpagenr(), 'orig_winnr': winnr(),
        \ 'winrest': winrestcmd(),
        \ }
  let s:st.plugins = s:plugins()
  let s:st.vimrc = tuner#vimrc#read()
  for p in s:st.plugins
    call s:options(p)
  endfor
  let s:st.bg = s:background()
  call s:refresh_items()
  if a:name !=# ''
    let found = filter(copy(s:st.plugins), 'v:val.name ==# a:name'
          \ . ' || substitute(v:val.name, ''^vim-\|\.vim$'', "", "g") ==# a:name')
    if empty(found)
      echohl ErrorMsg | echo s:t('Tuner: unknown plugin: %s', a:name) | echohl None
      return
    endif
    let s:st.sel = index(s:st.plugins, found[0])
    call s:enter(found[0])
  endif

  let help = {}
  call s:open_window()
  try
    let help = s:loop()
  finally
    call s:close_window()
  endtry
  if !empty(help)
    call s:open_help(help)
  endif
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
