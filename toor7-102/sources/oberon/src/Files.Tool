Files. The names are those in /PIXIPOGO, or whole, like /EFI/BOOT
Change, at the top: write your own names here.

System.Directory /
System.Directory *.Mod
System.Open Hello.Mod
System.CopyFiles Hello.Mod => First.Mod ~
System.RenameFiles First.Mod => Second.Mod ~
System.DeleteFiles Second.Mod ~
System.MakeFolder TEXTS
Edit.Store NewName.Text    the text with the caret, under a name
Find.Text word *.Mod    in all the texts; a click on a line goes there
Edit.Replace "old" "new"
Edit.Line 120

Kinds.Text    what a click on the name of a file does
Storing keeps the text that was there as Name.Bak
