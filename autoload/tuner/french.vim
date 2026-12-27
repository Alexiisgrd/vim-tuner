" autoload/tuner/french.vim - the French texts of the menu (g:tuner_french)
" License: MIT (see LICENSE)
"
" ASCII only, like the rest of the plugin: the accents are left out.

let s:save_cpo = &cpo
set cpo&vim

" The texts of the menu. A text that is not here stays in English.
let s:texts = {
      \ ' PLUGINS ': ' PLUGINS ',
      \ ' CHOICES ': ' CHOIX ',
      \ ' OPTIONS ': ' OPTIONS ',
      \ '/ to filter': '/ pour filtrer',
      \ 'Choose a value for %s:': 'Choisissez une valeur pour %s :',
      \ 'Nothing matches "%s".': 'Rien ne correspond a "%s".',
      \ '(no description)': '(pas de description)',
      \ '(no help file)': '(pas de fichier d''aide)',
      \ '(not set)': '(non definie)',
      \ 'The options of Vim itself.': 'Les options de Vim lui-meme.',
      \ 'The options of Vim itself, saved as "set" lines.':
      \   'Les options de Vim lui-meme, enregistrees en lignes "set".',
      \ 'Pathogen bundle': 'plugin de Pathogen',
      \ 'Vim package (start)': 'paquet de Vim (start)',
      \ 'Vim package (opt)': 'paquet de Vim (opt)',
      \ 'in ''runtimepath''': 'dans ''runtimepath''',
      \ 'enabled': 'active',
      \ 'disabled': 'desactive',
      \ ' when Vim restarts (now loaded)': ' au redemarrage de Vim (charge pour l''instant)',
      \ ' when Vim restarts (now not loaded)': ' au redemarrage de Vim (pas charge pour l''instant)',
      \ '   default: ': '   defaut : ',
      \ '   type: ': '   type : ',
      \ '   choices: ': '   choix : ',
      \ ' <CR> done  <Esc> clear ': ' <CR> valider  <Esc> effacer ',
      \ ' <Up>/<Down> move  <CR> apply  <Esc> back ': ' <Up>/<Down> bouger  <CR> appliquer  <Esc> retour ',
      \ ' <Up>/<Down> move  <CR> choose  <Esc> cancel ': ' <Up>/<Down> bouger  <CR> choisir  <Esc> annuler ',
      \ ' <Space> toggle  +/- change  <CR> go to  r reset  ? help ':
      \   ' <Space> bascule  +/- change  <CR> y aller  r defaut  ? aide ',
      \ ' <CR> open  <Space> on/off  ? help  / filter  q quit ':
      \   ' <CR> ouvrir  <Space> on/off  ? aide  / filtrer  q quitter ',
      \ ' <Space> toggle  +/- change  <CR> edit  r reset  ? help  h back ':
      \   ' <Space> bascule  +/- change  <CR> saisir  r defaut  ? aide  h retour ',
      \ ' ? help  q quit ': ' ? aide  q quitter ',
      \ 'Error: %s': 'Erreur : %s',
      \ 'Set %s = %s': 'Change : %s = %s',
      \ 'Saved: %s': 'Enregistre : %s',
      \ 'Reset %s to its default value': '%s a retrouve sa valeur par defaut',
      \ 'a number': 'un nombre',
      \ 'text, no quotes': 'du texte, sans guillemets',
      \ 'a Vim expression, e.g. [1, 2] or ''text''': 'une expression Vim, par exemple [1, 2] ou ''texte''',
      \ 'Cancelled': 'Annule',
      \ 'Error: "%s" is not a number': 'Erreur : "%s" n''est pas un nombre',
      \ 'Error: invalid expression: %s': 'Erreur : expression incorrecte : %s',
      \ 'Vim itself cannot be disabled': 'Vim lui-meme ne peut pas etre desactive',
      \ 'Vim package: move it to pack/*/opt/ to disable it':
      \   'Paquet de Vim : deplacez-le dans pack/*/opt/ pour le desactiver',
      \ 'Optional package: load it with :packadd %s': 'Paquet facultatif : chargez-le avec :packadd %s',
      \ 'Loaded by another plugin manager: disable it there':
      \   'Charge par un autre gestionnaire de plugins : desactivez-le la-bas',
      \ 'No "execute pathogen#infect()" line in %s': 'Pas de ligne "execute pathogen#infect()" dans %s',
      \ '%s will be disabled when Vim restarts': '%s sera desactive au redemarrage de Vim',
      \ '%s will be enabled when Vim restarts': '%s sera active au redemarrage de Vim',
      \ '%s has no saved setting': '%s n''a pas de reglage enregistre',
      \ 'Reset the %d saved settings of %s? (y/n)': 'Effacer les %d reglages enregistres de %s ? (o/n)',
      \ 'Reset %d settings of %s': '%d reglages effaces pour %s',
      \ 'No help file for %s': 'Pas de fichier d''aide pour %s',
      \ 'Tuner: no help for %s': 'Tuner : pas d''aide pour %s',
      \ 'Tuner: unknown plugin: %s': 'Tuner : plugin inconnu : %s',
      \ 'Tuner: not available in the command-line window':
      \   'Tuner : pas disponible dans la fenetre de ligne de commande',
      \ }

" The options of Vim listed in autoload/tuner/vimopts.vim.
let s:vim = {
      \ 'autoindent': 'Reprendre l''indentation de la ligne courante au debut d''une nouvelle ligne.',
      \ 'background': 'Dire a Vim si le fond du terminal est sombre (dark) ou clair (light).',
      \ 'colorcolumn': 'Colonnes de l''ecran a surligner, par exemple "80" ou "+1".',
      \ 'cursorcolumn': 'Surligner la colonne du curseur.',
      \ 'cursorline': 'Surligner la ligne du curseur.',
      \ 'expandtab': 'Inserer des espaces au lieu d''un caractere <Tab>.',
      \ 'hidden': 'Garder un tampon en memoire quand on le quitte, au lieu de le decharger.',
      \ 'hlsearch': 'Surligner tous les resultats de la derniere recherche.',
      \ 'ignorecase': 'Ignorer la casse dans les recherches.',
      \ 'incsearch': 'Montrer le resultat pendant la saisie d''une recherche.',
      \ 'laststatus': 'Quand montrer une barre d''etat : 0 jamais, 1 des deux fenetres, 2 toujours.',
      \ 'list': 'Montrer les tabulations et les espaces en fin de ligne (voir ''listchars'').',
      \ 'mouse': 'Activer la souris : "" jamais, "a" dans tous les modes, "n" normal, "nv" normal et visuel.',
      \ 'number': 'Montrer le numero devant chaque ligne.',
      \ 'relativenumber': 'Montrer le numero des lignes par rapport a celle du curseur.',
      \ 'ruler': 'Montrer la ligne et la colonne du curseur.',
      \ 'scrolloff': 'Nombre minimal de lignes a garder au-dessus et au-dessous du curseur.',
      \ 'shiftwidth': 'Nombre d''espaces de chaque niveau d''indentation (automatique ou non).',
      \ 'showcmd': 'Montrer la commande en cours de saisie sur la derniere ligne de l''ecran.',
      \ 'signcolumn': 'Quand afficher la colonne des signes.',
      \ 'smartcase': 'Tenir compte de la casse quand la recherche contient une majuscule.',
      \ 'softtabstop': 'Nombre d''espaces que vaut un <Tab> pendant la saisie.',
      \ 'spell': 'Activer la verification de l''orthographe.',
      \ 'splitbelow': 'Placer la nouvelle fenetre au-dessous de la fenetre courante.',
      \ 'splitright': 'Placer la nouvelle fenetre a droite de la fenetre courante.',
      \ 'tabstop': 'Nombre d''espaces que vaut un <Tab> dans le fichier.',
      \ 'textwidth': 'Largeur maximale du texte saisi, 0 pour ne pas la limiter.',
      \ 'wildmenu': 'Montrer les possibilites au-dessus de la ligne de commande avec <Tab>.',
      \ 'wrap': 'Replier les lignes plus longues que la largeur de la fenetre.',
      \ }

function! tuner#french#text(text) abort
  return get(s:texts, a:text, a:text)
endfunction

" The description of an option of Vim, '' when there is none.
function! tuner#french#vim(name) abort
  return get(s:vim, a:name, '')
endfunction

let &cpo = s:save_cpo
unlet s:save_cpo
