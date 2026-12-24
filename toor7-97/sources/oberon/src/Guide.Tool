How this Oberon works

There is no command line, and no program that starts and ends.
There are texts and modules. A command is a module, a dot and one
of its procedures, like Hello.Do, written in any text.

TOOLS
  A text whose name ends in .Tool, a list, and the log are there to be
  clicked: what can be done is underlined. They cannot
  be spoiled by a key; Change, at the top, makes a tool a text like
  the others, so you can put your own lines in it.
  What you write while the pointer is in a tool goes into the log,
  and there Enter calls it.

TEXTS (programs, letters, songs)
  left button     the place where you write; dragged: a selection;
                  two clicks: a word; three: a line
  right button    calls the command under the pointer, or opens the
                  file (also: the middle button, or Ctrl + left)
  Ctrl+C X V      copy, cut, put        Ctrl+Z    back
  Ctrl+S          store                 Ctrl+F    find again
  Ctrl+Enter, F9  the command where you write

WINDOWS
  Dragged by its title, a window moves, also to the other side.
  The line between left and right can be dragged too.
  A text scrolls with the right button held and pulled up or down,
  with the strip on its left, or with Ctrl + up, down.
  F10 the next window.     F1 the kernel, F2 back here.

WHAT STANDS AFTER A COMMAND
  Names and numbers. ^ is what you selected last, * the text on the
  left where you wrote last, ~ ends a list.

WHEN SOMETHING GOES WRONG
  A mistake in a program stops nothing: the log says what it was and
  in which line, and a click on that line goes there.
  Ctrl+C stops a command that does not end.
  A window closed by mistake: System.Recall

The modules live in the cells of a cube, 7 x 7 x 7: Cube.Open
More: System.Tool   Files.Tool   Net.Tool   Linux.Tool   Build.Tool
