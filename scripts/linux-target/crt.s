# The start and end files of a C link, x86_64-linux. One of crti, crtn, crtbegin, crtbeginS, crtend, crtendS is defined.
# crt1.o is not here: the RTL has its own (cprt0, si_c).
        .section .note.GNU-stack,"",@progbits

.ifdef crti
        .section .init,"ax",@progbits
        .globl  _init
        .hidden _init
        .type   _init,@function
_init:  subq    $8,%rsp
        .section .fini,"ax",@progbits
        .globl  _fini
        .hidden _fini
        .type   _fini,@function
_fini:  subq    $8,%rsp
.endif

.ifdef crtn
        .section .init,"ax",@progbits
        addq    $8,%rsp
        ret
        .section .fini,"ax",@progbits
        addq    $8,%rsp
        ret
.endif

.ifdef crtbegin
        .data
        .balign 8
        .globl  __dso_handle
        .hidden __dso_handle
__dso_handle:
        .quad   0
.endif

# in a library: what atexit registered from it runs when it is unloaded
.ifdef crtbeginS
        .section .data.rel.local,"aw",@progbits
        .balign 8
        .globl  __dso_handle
        .hidden __dso_handle
__dso_handle:
        .quad   __dso_handle
        .text
        .weak   __cxa_finalize
        .type   finalize,@function
finalize:
        cmpq    $0,__cxa_finalize@GOTPCREL(%rip)
        je      1f
        subq    $8,%rsp
        movq    __dso_handle(%rip),%rdi
        call    *__cxa_finalize@GOTPCREL(%rip)
        addq    $8,%rsp
1:      ret
        .section .fini_array,"aw",@fini_array
        .balign 8
        .quad   finalize
.endif

# the unwinder reads .eh_frame up to a zero
.ifdef crtend
        .section .eh_frame,"a",@progbits
        .balign 4
        .long   0
.endif
.ifdef crtendS
        .section .eh_frame,"a",@progbits
        .balign 4
        .long   0
.endif
