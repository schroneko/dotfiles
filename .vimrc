set number
set cursorline
set clipboard+=unnamed
set laststatus=0
set cmdheight=1
set title
set titlestring=%t
set shortmess+=F
set noshowcmd
set noshowmode
set signcolumn=no
set autoread
set nobackup
set noswapfile
set backspace=indent,eol,start
set whichwrap=h,l

syntax on
filetype plugin indent on
set hlsearch
set incsearch
set ignorecase
set smartcase
set autoindent
set expandtab
set tabstop=4
set shiftwidth=4
set ambiwidth=double
set wildmenu
set wildmode=longest:full,full

autocmd FileType javascript,typescript,json,yaml setlocal tabstop=2 shiftwidth=2

inoremap jj <ESC>
nnoremap <Esc><Esc> :nohlsearch<Enter>
nnoremap ;; :
cnoreabbrev %y silent %y


let s:required_path_entries = ['/opt/homebrew/bin', '/usr/local/bin', '/usr/bin', '/bin', '/usr/sbin', '/sbin']
let s:stable_path_entries = split($PATH, ':')
for s:path_entry in s:required_path_entries
    if isdirectory(s:path_entry) && index(s:stable_path_entries, s:path_entry) < 0
        call add(s:stable_path_entries, s:path_entry)
    endif
endfor
let s:stable_path = join(s:stable_path_entries, ':')

function! s:with_stable_path(command) abort
    return '/usr/bin/env PATH=' . shellescape(s:stable_path) . ' ' . a:command
endfunction

function! s:resolve_executable(name) abort
    let l:candidates = [
                \ exepath(a:name),
                \ '/opt/homebrew/bin/' . a:name,
                \ '/usr/local/bin/' . a:name,
                \ ]

    for l:candidate in l:candidates
        if !empty(l:candidate) && executable(l:candidate)
            return l:candidate
        endif
    endfor

    return a:name
endfunction

let s:npx = s:resolve_executable('npx')

function! RunFormatAndFix()
    let l:view = winsaveview()
    let l:ext = expand('%:e')
    if empty(l:ext) && &filetype ==# 'markdown'
        let l:ext = 'md'
    endif
    let l:tempfile = tempname() . '.' . l:ext

    try
        call writefile(getline(1, '$'), l:tempfile)

        let l:cmd_oxfmt = s:with_stable_path(shellescape(s:npx) . ' --yes oxfmt ' . shellescape(l:tempfile))
        let l:oxfmt_output = system(l:cmd_oxfmt)

        if v:shell_error != 0
            if l:oxfmt_output =~ 'Expected at least one target file'
                echo "oxfmt: skipped (unsupported file type)"
                return
            endif
            echoerr "oxfmt failed! " . l:oxfmt_output
            return
        endif

        echo "oxfmt: OK... "

        echo "Formatted (oxfmt) ✨"

        let l:final_lines = readfile(l:tempfile)
        let l:current_lines = getline(1, '$')

        if l:final_lines != l:current_lines
            silent %delete _
            call setline(1, l:final_lines)
        endif
        call winrestview(l:view)
        redraw
    finally
        call delete(l:tempfile)
    endtry
endfunction

nnoremap <C-=> :call RunFormatAndFix()<CR>
inoremap <C-=> <C-o>:call RunFormatAndFix()<CR>
nnoremap <Esc>[61;5u :call RunFormatAndFix()<CR>
inoremap <Esc>[61;5u <C-o>:call RunFormatAndFix()<CR>
nnoremap [61;5u :call RunFormatAndFix()<CR>
inoremap [61;5u <C-o>:call RunFormatAndFix()<CR>

augroup TerminalAppCtrlEqual
    autocmd!
    autocmd FileType markdown nnoremap <buffer> <C-]> :call RunFormatAndFix()<CR>
    autocmd FileType markdown inoremap <buffer> <C-]> <C-o>:call RunFormatAndFix()<CR>
augroup END

let &makeprg = fnameescape(s:npx) . ' oxlint --type-aware %'
set errorformat=%f:%l:%c:\ %m
command! Lint silent make | redraw! | copen
