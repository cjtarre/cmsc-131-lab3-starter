;
; lines.asm - index_lines, a file buffer to a list of lines. Callable from C.
;
; This is your starting point: it assembles and links as-is, so the build
; works before you write any code. Right now it returns 0 lines, which makes
; rengrep print nothing. Your job is to replace that with the index
; described below.
;
; The contract, from driver.c:
;
;       int max                     [ebp+20]
;       struct line *out            [ebp+16]
;       int len                     [ebp+12]
;       char *buf                   [ebp+8]
;
;       struct line { int offset; int length; };
;
; Fill out with one entry per line and return the number of entries
; written. The capacity is a hard limit: stop when out is full and return
; what you wrote. max == 0 writes nothing and returns 0.
;
; Requirements from the manual:
;
;   * A line's length EXCLUDES its trailing newline.
;   * A file with no trailing newline still indexes its last line.
;   * An empty file (len == 0) has zero lines.
;   * Preserve ebx, esi, edi, and ebp. Return the count in eax.
;   * No calls into the C standard library.
;
; The manual calls this "buffer to line index". Walk the buffer, find the
; newlines yourself, and record where each line starts and how long it
; is. The driver reads the file into one buffer and uses your index to
; treat it as a list of lines.
;

; Windows C puts a leading underscore on every exported name. Linux C does
; not. The Makefile passes -d ELF_TYPE on Linux. This block then respells
; the names below to match. asm_io.inc does the same for _asm_main in the
; bootcamp blocks. Leave this block alone.
%ifdef ELF_TYPE
  %define _index_lines index_lines
  section .note.GNU-stack noalloc noexec nowrite progbits
%endif

segment .text
        global  _index_lines

_index_lines:
        enter   0,0
        push    ebx                ; preserve callee-saved registers
        push    esi
        push    edi

        ;
        ; TODO: build the index.
        ;
        ; Walk buf looking for newline bytes (0x0A). Each newline closes
        ; the line that ended before it. The tricky cases:
        ;
        ;   * If the file does not end with a newline, the bytes after the
        ;     last newline still form a line. The last entry has no
        ;     newline and must still be indexed.
        ;   * An empty file produces zero lines, not one empty line.
        ;
        ; Watch the max capacity too. out holds max entries. A file of len
        ; bytes has at most len lines, when every byte is a newline, so the
        ; caller's max is always big enough. The routine must still stop
        ; writing at max.
        ;

        ; Initialize buffer pointers and counters.
        mov     esi, [ebp+8]        ; input buffer
        mov     edi, [ebp+16]       ; next output entry
        xor     eax, eax           ; entries written
        xor     ebx, ebx           ; current line's start offset
        xor     ecx, ecx           ; current byte offset

.scan:
        ; Check output capacity before recording another line.
        cmp     eax, [ebp+20]
        jge     .done              ; output array is full

        ; Check whether all input bytes have been scanned.
        cmp     ecx, [ebp+12]
        jge     .end_of_buffer

        ; A newline marks the end of the current line.
        cmp     byte [esi+ecx], 0x0A
        jne     .advance           ; continue if not a newline

        ; Record the line's offset and length.
        mov     [edi], ebx         ; entry.offset = line start
        mov     edx, ecx
        sub     edx, ebx           ; length = current offset - line start
        mov     [edi+4], edx       ; entry.length = newline offset - line start
        add     edi, 8             ; move past the two 4-byte fields
        inc     eax                ; count the recorded line
        lea     ebx, [ecx+1]       ; next line starts after the newline

.advance:
        inc     ecx                ; move to the next byte
        jmp     .scan              ; continue scanning

.end_of_buffer:
        ; Record remaining text if the file has no trailing newline.
        mov     edx, ecx
        sub     edx, ebx           ; length of the final line
        jle     .done              ; no bytes left to index

        mov     [edi], ebx         ; final line's start offset
        mov     [edi+4], edx       ; final line's length
        inc     eax                ; count the final entry

.done:
        ; Restore registers and return the line count in eax.
        pop     edi
        pop     esi
        pop     ebx
        leave
        ret