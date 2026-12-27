" Run the tests from the root of the repository:
"
"   test/run.sh [path/to/vim]
"
" The exit code is 0 when every test passes.

set nocompatible
let s:root = expand('<sfile>:p:h:h')
execute 'set runtimepath^=' . fnameescape(s:root)
runtime plugin/tuner.vim

let s:results = []

" A fake Vim directory with plugins of every kind, and a fake vimrc.
function! s:make_fixture() abort
  let dir = tempname()
  let v = dir . '/vimfiles'
  call mkdir(v . '/bundle/vim-alpha/doc', 'p')
  call mkdir(v . '/bundle/vim-alpha/plugin', 'p')
  call mkdir(v . '/bundle/vim-beta/plugin', 'p')
  call mkdir(v . '/pack/foo/start/gamma/plugin', 'p')
  call mkdir(v . '/pack/foo/opt/delta/plugin', 'p')
  call writefile([
        \ '*alpha.txt*  Alpha does things.',
        \ '',
        \ '                                                  *g:alpha_size*',
        \ 'g:alpha_size        Size of the thing. Default: 10',
        \ '',
        \ '*g:alpha_enable*',
        \ '  Set to 1 to enable alpha. Default: 0',
        \ '',
        \ '                                                  *g:alpha_mode*',
        \ '                                                  *g:alpha_style*',
        \ 'Both select the mode. Default: ''fast''',
        \ ], v . '/bundle/vim-alpha/doc/alpha.txt')
  call writefile(['let s:x = get(g:, ''alpha_hidden'', 5)',
        \ 'let g:loaded_alpha = get(g:, ''loaded_alpha'', 1)'],
        \ v . '/bundle/vim-alpha/plugin/alpha.vim')
  call writefile([''], v . '/bundle/vim-beta/plugin/beta.vim')
  call writefile([''], v . '/pack/foo/start/gamma/plugin/gamma.vim')
  call writefile([''], v . '/pack/foo/opt/delta/plugin/delta.vim')
  call writefile(['set nocompatible', 'execute pathogen#infect()', 'syntax on'],
        \ dir . '/vimrc')
  let &packpath = v
  let &runtimepath = join([s:root, v, v . '/bundle/vim-alpha',
        \ v . '/pack/foo/start/gamma', $VIMRUNTIME], ',')
  let g:tuner_vimrc = dir . '/vimrc'
  return dir
endfunction

function! Test_parse_default() abort
  call assert_equal([1, 12], tuner#scan#parse_default('Height. Default: 12'))
  call assert_equal([1, 'x y'], tuner#scan#parse_default('(default: ''x y'')'))
  call assert_equal([1, ['a', 'b']], tuner#scan#parse_default('Default: [''a'', ''b'']'))
  call assert_equal([1, 0], tuner#scan#parse_default('Default value is 0.'))
  call assert_equal([0, ''], tuner#scan#parse_default('Default: unset'))
  call assert_equal([0, ''], tuner#scan#parse_default('No default here'))
endfunction

function! Test_parse_doc() abort
  let dir = s:make_fixture()
  let opts = tuner#scan#parse_doc(readfile(dir . '/vimfiles/bundle/vim-alpha/doc/alpha.txt'))
  call assert_equal(['g:alpha_size', 'g:alpha_enable', 'g:alpha_mode', 'g:alpha_style'],
        \ map(copy(opts), 'v:val.key'))
  call assert_equal('Size of the thing. Default: 10', opts[0].description)
  call assert_equal(10, opts[0].default)
  call assert_equal('Set to 1 to enable alpha. Default: 0', opts[1].description)
  call assert_equal('fast', opts[2].default)
  call assert_equal('fast', opts[3].default)
endfunction

function! Test_parse_code() abort
  let opts = tuner#scan#parse_code(['let a = get(g:, ''foo_bar'', [1, 2])',
        \ '" get(g:, ''commented'', 1)', 'if get(g:, "foo_x", 0) && get(g:, ''foo_y'', s:z)',
        \ 'let g:loaded_foo = get(g:, ''loaded_foo'', 1)'])
  call assert_equal(['g:foo_bar', 'g:foo_x', 'g:foo_y'], map(copy(opts), 'v:val.key'))
  call assert_equal([1, 2], opts[0].default)
  call assert_equal(0, opts[2].has_default)
endfunction

function! Test_scan() abort
  call s:make_fixture()
  let plugins = map(tuner#scan#plugins(), '[v:val.name, v:val.manager, v:val.loaded]')
  " (the repository itself is in 'runtimepath' too: leave it out)
  call assert_equal([['delta', 'opt', 0], ['gamma', 'pack', 1], ['vim-alpha', 'pathogen', 1],
        \ ['vim-beta', 'pathogen', 0]],
        \ filter(plugins, 'v:val[0] !=# fnamemodify(s:root, ":t")'))
  let alpha = {'name': 'vim-alpha', 'path': &packpath . '/bundle/vim-alpha'}
  let opts = tuner#scan#options(alpha)
  call assert_equal(['g:alpha_enable', 'g:alpha_hidden', 'g:alpha_mode', 'g:alpha_size',
        \ 'g:alpha_style'], map(copy(opts), 'v:val.key'))
  call assert_equal(['bool', 'number', 'string', 'number', 'string'],
        \ map(copy(opts), 'v:val.type'))
  call assert_equal('Alpha does things.', tuner#scan#summary(alpha))
  " Declared options win over the guessed ones.
  call tuner#register('vim-alpha', {'description': 'Declared.', 'options': [
        \ {'name': 'alpha_mode', 'type': 'choice', 'choices': ['fast', 'slow'],
        \  'default': 'fast', 'description': 'The mode.'}]})
  let opts = tuner#scan#options(alpha)
  call assert_equal('choice', opts[2].type)
  call assert_equal('The mode.', opts[2].description)
  call assert_equal('Declared.', tuner#scan#summary(alpha))
  unlet g:tuner_registry
endfunction

function! Test_vimrc() abort
  let dir = s:make_fixture()
  let f = g:tuner_vimrc
  call assert_equal(['set nocompatible', 'execute pathogen#infect()', 'syntax on'], readfile(f))
  call assert_equal('', tuner#vimrc#write({'g:a': 'let g:a = 1', '&number': 'set number'}, ['vim-x']))
  let lines = readfile(f)
  call assert_equal(['set nocompatible',
        \ '" >>> tuner-disabled >>> plugins disabled with :Tuner (vim-tuner)',
        \ 'let g:pathogen_blacklist = get(g:, ''pathogen_blacklist'', []) + [''vim-x'']',
        \ '" <<< tuner-disabled <<<',
        \ 'execute pathogen#infect()', 'syntax on', '',
        \ '" >>> tuner >>> settings made with :Tuner, kept up to date by vim-tuner',
        \ 'set number', 'let g:a = 1', '" <<< tuner <<<'], lines)
  call assert_true(filereadable(f . '.tuner.bak'))
  let data = tuner#vimrc#read()
  call assert_equal({'g:a': 'let g:a = 1', '&number': 'set number'}, data.settings)
  call assert_equal(['vim-x'], data.disabled)
  call assert_equal(1, data.pathogen)
  " Removing everything gives back the original file.
  call assert_equal('', tuner#vimrc#write({}, []))
  call assert_equal(['set nocompatible', 'execute pathogen#infect()', 'syntax on'], readfile(f))
  " Disabling a plugin needs the Pathogen line.
  call writefile(['syntax on'], f)
  call assert_match('no "execute pathogen#infect()" line', tuner#vimrc#write({}, ['x']))
  " Lines for each kind of value.
  call assert_equal('let g:x = ''it''''s''', tuner#vimrc#line('g:x', "it's", 'string'))
  call assert_equal('set nonumber', tuner#vimrc#line('&number', 0, 'bool'))
  call assert_equal('set colorcolumn=80\ +1', tuner#vimrc#line('&colorcolumn', '80 +1', 'string'))
  call assert_equal('&number', tuner#vimrc#key('set nonumber'))
  call assert_equal('&tabstop', tuner#vimrc#key('set tabstop=4'))
  call assert_equal('g:x_y', tuner#vimrc#key('let g:x_y = [1]'))
endfunction

" The French texts: README.fr.md, the help (same tags as in English), and the
" descriptions of the options shown by vim-tuner.
function! Test_french() abort
  let tags = {}
  for ext in ['txt', 'frx']
    let tags[ext] = []
    let file = glob(s:root . '/doc/*.' . ext)
    for line in readfile(file)
      call assert_true(strdisplaywidth(line) <= 80, file . ': ' . line)
      call assert_notmatch('[^\x01-\x7e]', line, file)
      call substitute(line, '\%(^\|\s\)\*\zs[^* \t|]\+\ze\*\%(\s\|$\)', '\=add(tags[ext], submatch(0))', 'g')
    endfor
  endfor
  call assert_equal(uniq(sort(tags.txt)), uniq(sort(tags.frx)))
  call assert_true(filereadable(s:root . '/README.fr.md'))
  for spec in values(get(g:, 'tuner_registry', {}))
    for item in [spec] + get(spec, 'options', [])
      call assert_true(get(item, 'description_fr', '') !=# '', string(item))
      call assert_notmatch('[^\x01-\x7e]', get(item, 'description_fr', ''))
    endfor
  endfor
endfunction

function! Test_commands() abort
  call s:make_fixture()
  call assert_equal(2, exists(':Tuner'))
  call assert_equal(['vim', 'vim-alpha', 'vim-beta'],
        \ filter(tuner#complete('vim', 'Tuner vim', 9), 'v:val !=# fnamemodify(s:root, ":t")'))
endfunction

" Drive the menu with typed keys.
function! Test_interactive() abort
  " script(1) may send an end-of-file (CTRL-D) to the terminal: drop it.
  sleep 300m
  while getchar(1)
    call getchar()
  endwhile
  let dir = s:make_fixture()
  set laststatus=2 showtabline=1 tabstop=8 nonumber
  unlet! g:alpha_enable g:alpha_size g:alpha_mode
  " Toggle a bool, increase a number, type a string.
  call feedkeys(" jjj+k\<CR>\<C-u>slow\<CR>q", 't')
  Tuner vim-alpha
  call assert_equal(1, g:alpha_enable)
  call assert_equal(11, g:alpha_size)
  call assert_equal('slow', g:alpha_mode)
  call assert_equal(1, tabpagenr('$'))
  call assert_equal(0, bufexists('[Tuner]'))
  call assert_equal([2, 1], [&laststatus, &showtabline])
  let lines = readfile(g:tuner_vimrc)
  call assert_equal(['let g:alpha_enable = 1', 'let g:alpha_mode = ''slow''',
        \ 'let g:alpha_size = 11'], lines[-4 : -2])

  " Reset an option.
  call feedkeys("rq", 't')
  Tuner vim-alpha
  call assert_equal(0, g:alpha_enable)
  call assert_equal(-1, index(readfile(g:tuner_vimrc), 'let g:alpha_enable = 1'))

  " Disable a Pathogen bundle, from the plugin list.
  call feedkeys("jjj q", 't')
  Tuner
  call assert_equal(2, index(readfile(g:tuner_vimrc),
        \ 'let g:pathogen_blacklist = get(g:, ''pathogen_blacklist'', []) + [''vim-alpha'']'))

  " From the list of plugins, the filter finds an option of any plugin:
  " change it from there...
  call feedkeys("/alpha_si\<CR>+q", 't')
  Tuner
  call assert_equal(12, g:alpha_size)
  " ... or jump to it in its plugin (<CR>), then reset it there.
  call feedkeys("/alpha_mo\<CR>\<CR>rq", 't')
  Tuner
  call assert_equal('fast', g:alpha_mode)
  call assert_equal(-1, index(readfile(g:tuner_vimrc), 'let g:alpha_mode = ''slow'''))

  " Vim options, found with the filter: tabstop, number, laststatus.
  call feedkeys("/tabstop\<CR>+\<Esc>/number\<CR> \<Esc>/laststatus\<CR>+q", 't')
  Tuner vim
  call assert_equal([9, 1, 0], [&tabstop, &number, &laststatus])
  let lines = readfile(g:tuner_vimrc)
  call assert_true(index(lines, 'set tabstop=9') >= 0)
  call assert_true(index(lines, 'set number') >= 0)
  call assert_true(index(lines, 'set laststatus=0') >= 0)
  set laststatus=2 tabstop=8 nonumber

  " A registered option: choices from a function, on_change, save: 0.
  let g:changes = []
  call tuner#register('vim-alpha', {'options': [
        \ {'name': 'alpha_mode', 'type': 'choice', 'choices': 'AlphaModes',
        \  'default': 'fast', 'save': 0, 'on_change': 'AlphaChanged'}]})
  call feedkeys("jj+ q", 't')
  Tuner vim-alpha
  call assert_equal('turbo', g:alpha_mode)
  call assert_equal([['g:alpha_mode', 'slow'], ['g:alpha_mode', 'turbo']], g:changes)
  call assert_equal([], filter(readfile(g:tuner_vimrc), 'v:val =~# "alpha_mode"'))
  call feedkeys("jjrq", 't')
  Tuner vim-alpha
  call assert_equal('fast', g:alpha_mode)
  call assert_equal(['g:alpha_mode', 'fast'], g:changes[-1])
  " <CR> on a choice: the list of the choices, arrows and <CR> to choose...
  call feedkeys("jj\<CR>\<Down>\<Down>\<CR>q", 't')
  Tuner vim-alpha
  call assert_equal('turbo', g:alpha_mode)
  " ... <Esc> to leave it without a change.
  call feedkeys("jj\<CR>\<Up>\<Esc>q", 't')
  Tuner vim-alpha
  call assert_equal('turbo', g:alpha_mode)
  call assert_equal(1, tabpagenr('$'))
  " With 'preview', <CR> applies and stays in the list.
  call tuner#register('vim-alpha', {'options': [
        \ {'name': 'alpha_mode', 'type': 'choice', 'choices': 'AlphaModes', 'preview': 1,
        \  'default': 'fast', 'save': 0, 'on_change': 'AlphaChanged'}]})
  let g:changes = []
  call feedkeys("jj\<CR>gg\<CR>\<Down>\<CR>\<Esc>q", 't')
  Tuner vim-alpha
  call assert_equal('slow', g:alpha_mode)
  call assert_equal([['g:alpha_mode', 'fast'], ['g:alpha_mode', 'slow']], g:changes)
  call assert_equal(1, tabpagenr('$'))
  unlet g:tuner_registry g:changes
endfunction

" The menu in French: g:tuner_french.
function! Test_french_menu() abort
  let dir = s:make_fixture()
  let doc = dir . '/vimfiles/bundle/vim-alpha/doc'
  call writefile(['*alpha.txt*  Alpha fait des choses.', '',
        \ '                                                  *g:alpha_size*',
        \ 'g:alpha_size        Taille de la chose. Defaut : 10'], doc . '/alpha.frx')
  let alpha = {'name': 'vim-alpha', 'path': dir . '/vimfiles/bundle/vim-alpha',
        \ 'manager': 'pathogen', 'loaded': 1}
  call tuner#register('vim-alpha', {'options': [
        \ {'name': 'alpha_mode', 'type': 'choice', 'choices': ['a', 'b'], 'default': 'a',
        \  'description': 'The mode.', 'description_fr': 'Le mode.', 'on_change': 'AlphaScreen'},
        \ {'name': 'alpha_size', 'type': 'number', 'default': 10, 'on_change': 'AlphaScreen'},
        \ {'name': 'alpha_enable', 'type': 'bool', 'default': 0, 'on_change': 'AlphaScreen'}]})
  call assert_equal('Alpha does things.', tuner#scan#summary(alpha))
  call assert_equal('Alpha fait des choses.', tuner#scan#summary(alpha, 'fr'))
  " Off by default: English.
  unlet! g:tuner_french g:alpha_mode g:alpha_size g:alpha_enable
  call assert_equal(['The mode.', 'OPTIONS', '/ to filter'], s:menu_texts('jj ', ['The mode.', 'OPTIONS', '/ to filter']))
  let g:tuner_french = 1
  let wanted = ['Le mode.', 'defaut : ', '/ pour filtrer', '? aide']
  call assert_equal(wanted, s:menu_texts('jj ', wanted))
  " From the French help, and in English when there is no French text.
  let wanted = ['Taille de la chose.']
  call assert_equal(wanted, s:menu_texts('jjj+', wanted))
  let wanted = ['Set to 1 to enable alpha.']
  call assert_equal(wanted, s:menu_texts(' ', wanted))
  " The options of Vim, all with a French text.
  for opt in tuner#vimopts#list()
    call assert_true(opt.description_fr !=# '', opt.key)
  endfor
  " The filter looks in the French texts.
  let wanted = ['/ taille']
  call assert_equal(wanted, s:menu_texts("/taille\<CR>+", wanted))
  " Switched in the menu, saved, and at work at once.
  let g:tuner_french = 0
  call feedkeys("/tuner_french\<CR> q", 't')
  Tuner
  call assert_equal(1, g:tuner_french)
  call assert_true(index(readfile(g:tuner_vimrc), 'let g:tuner_french = 1') >= 0)
  " The help of the option in the language of the menu, with help tags or not.
  for tags in [0, 1]
    if tags
      execute 'helptags ' . fnameescape(doc)
    endif
    for [french, file] in [[1, 'alpha.frx'], [0, 'alpha.txt']]
      let g:tuner_french = french
      call feedkeys('jjj?', 't')
      Tuner vim-alpha
      call assert_equal([file, 'help'], [expand('%:t'), &filetype])
      call assert_equal(2, winnr('$'))
      call assert_match('g:alpha_size', getline('.'))
      bwipeout!
    endfor
  endfor
  " No French help: the English one.
  call delete(doc . '/alpha.frx')
  call delete(doc . '/tags-fr')
  let g:tuner_french = 1
  call feedkeys('jjj?', 't')
  Tuner vim-alpha
  call assert_equal('alpha.txt', expand('%:t'))
  bwipeout!
  unlet g:tuner_french g:tuner_registry
endfunction

" The {texts} that the menu of vim-alpha shows when {keys} change an option.
function! s:menu_texts(keys, texts) abort
  let g:screen = ''
  call feedkeys(a:keys . 'q', 't')
  Tuner vim-alpha
  return filter(copy(a:texts), 'stridx(g:screen, v:val) >= 0')
endfunction

function! AlphaScreen(key, value) abort
  let g:screen = join(getline(1, '$'), "\n")
endfunction

function! AlphaModes() abort
  return ['fast', 'slow', 'turbo']
endfunction

function! AlphaChanged(key, value) abort
  call add(g:changes, [a:key, a:value])
  return 'changed'
endfunction

let s:tests = ['Test_parse_default', 'Test_parse_doc', 'Test_parse_code', 'Test_scan',
      \ 'Test_vimrc', 'Test_commands', 'Test_french', 'Test_interactive', 'Test_french_menu']
if $TUNER_TESTS !=# ''
  let s:tests = split($TUNER_TESTS)
endif
let s:failed = 0
let s:save_rtp = &runtimepath
let s:save_pp = &packpath
for s:name in s:tests
  let v:errors = []
  try
    call call(s:name, [])
  catch
    call add(v:errors, v:exception . ' @ ' . v:throwpoint)
  endtry
  let &runtimepath = s:save_rtp
  let &packpath = s:save_pp
  if empty(v:errors)
    call add(s:results, 'ok   ' . s:name)
  else
    let s:failed += 1
    call add(s:results, 'FAIL ' . s:name)
    call extend(s:results, map(copy(v:errors), '"     " . v:val'))
  endif
endfor

function! s:patch_level() abort
  let n = 0
  while has('patch' . (n + 1))
    let n += 1
  endwhile
  return n
endfunction

call add(s:results, printf('%s -- Vim %d.%d.%d', s:failed ? 'FAILED' : 'PASSED',
      \ v:version / 100, v:version % 100, s:patch_level()))

if $TUNER_TEST_OUT !=# ''
  call writefile(s:results, $TUNER_TEST_OUT)
else
  for s:line in s:results
    verbose echo s:line . "\n"
  endfor
endif
if s:failed
  cquit!
endif
qall!
