MODULE OllGL6;  (* GL 6t (24 nov 2026, Pixipogo 44): OllGL6 made of OllGL7. Desk6, Shell, Nora and the others still call
     OllGL6, and now they all draw into the one frame of OllGL7, so Nora can put pictures (textures) among them.
     Every procedure here only calls the one of OllGL7 with the same name. English names since 15.12.2026.
     Pion & Claude, 24.11.2026 *)

  IMPORT OllGL7;

  PROCEDURE RGB*(r, g, b: INTEGER): INTEGER;
  BEGIN RETURN OllGL7.RGB(r, g, b)
  END RGB;

  PROCEDURE Begin*(bgColor: INTEGER);
  BEGIN OllGL7.Begin(bgColor)
  END Begin;

  PROCEDURE Reserve*(rows: INTEGER);
  BEGIN OllGL7.Reserve(rows)
  END Reserve;

  PROCEDURE Camera*(x, y, z, x1, y1, z1, angle: REAL);
  BEGIN OllGL7.Camera(x, y, z, x1, y1, z1, angle)
  END Camera;

  PROCEDURE Fog*(de, till: REAL);
  BEGIN OllGL7.Fog(de, till)
  END Fog;

  PROCEDURE Light*(f: REAL);
  BEGIN OllGL7.Light(f)
  END Light;

  PROCEDURE PointLight*(x, y, z, radius, power: REAL; c: INTEGER);
  BEGIN OllGL7.PointLight(x, y, z, radius, power, c)
  END PointLight;

  PROCEDURE Triangle*(x0, y0, z0, x1, y1, z1, x2, y2, z2: REAL; c: INTEGER);
  BEGIN OllGL7.Triangle(x0, y0, z0, x1, y1, z1, x2, y2, z2, c)
  END Triangle;

  PROCEDURE Quad*(x0, y0, z0, x1, y1, z1, x2, y2, z2, x3, y3, z3: REAL; c: INTEGER);
  BEGIN OllGL7.Quad(x0, y0, z0, x1, y1, z1, x2, y2, z2, x3, y3, z3, c)
  END Quad;

  PROCEDURE Cube*(x, y, z, wd: REAL; c: INTEGER);
  BEGIN OllGL7.Cube(x, y, z, wd, c)
  END Cube;

  PROCEDURE Disc*(x, y, z, r: REAL; n, c: INTEGER);
  BEGIN OllGL7.Disc(x, y, z, r, n, c)
  END Disc;

  PROCEDURE Triangle2D*(x0, y0, x1, y1, x2, y2, c: INTEGER);
  BEGIN OllGL7.Triangle2D(x0, y0, x1, y1, x2, y2, c)
  END Triangle2D;

  PROCEDURE Rect2D*(x, y, wd, hgt, c: INTEGER);
  BEGIN OllGL7.Rect2D(x, y, wd, hgt, c)
  END Rect2D;

  PROCEDURE Circle2D*(x, y, r, c: INTEGER);
  BEGIN OllGL7.Circle2D(x, y, r, c)
  END Circle2D;

  PROCEDURE Ring2D*(x, y, r, thick, c: INTEGER);
  BEGIN OllGL7.Ring2D(x, y, r, thick, c)
  END Ring2D;

  PROCEDURE Line2D*(x0, y0, x1, y1, thick, c: INTEGER);
  BEGIN OllGL7.Line2D(x0, y0, x1, y1, thick, c)
  END Line2D;

  PROCEDURE Char2D*(x, y: INTEGER; ch: CHAR; m, c: INTEGER);
  BEGIN OllGL7.Char2D(x, y, ch, m, c)
  END Char2D;

  PROCEDURE Film2D*(x, y, wd, hgt: INTEGER);
  BEGIN OllGL7.Film2D(x, y, wd, hgt)
  END Film2D;

  PROCEDURE Text2D*(x, y: INTEGER; s: ARRAY OF CHAR; m, c: INTEGER);
  BEGIN OllGL7.Text2D(x, y, s, m, c)
  END Text2D;

  PROCEDURE Number2D*(x, y, n, m, c: INTEGER);
  BEGIN OllGL7.Number2D(x, y, n, m, c)
  END Number2D;

  PROCEDURE Round2D*(x, y, wd, hgt, r, c: INTEGER);
  BEGIN OllGL7.Round2D(x, y, wd, hgt, r, c)
  END Round2D;

  PROCEDURE View*(x, y, wd, hgt: INTEGER);
  BEGIN OllGL7.View(x, y, wd, hgt)
  END View;

  PROCEDURE Shift*(dx: INTEGER);
  BEGIN OllGL7.Shift(dx)
  END Shift;

  PROCEDURE Shifted*(): INTEGER;
  BEGIN RETURN OllGL7.Shifted()
  END Shifted;

  PROCEDURE Bold*(on: BOOLEAN);
  BEGIN OllGL7.Bold(on)
  END Bold;

  PROCEDURE Write2D*(x, y: INTEGER; s: ARRAY OF CHAR; wd, c: INTEGER);
  BEGIN OllGL7.Write2D(x, y, s, wd, c)
  END Write2D;

  PROCEDURE Raw2D*(x, y: INTEGER; s: ARRAY OF CHAR; wd, c: INTEGER);
  BEGIN OllGL7.Raw2D(x, y, s, wd, c)
  END Raw2D;

  PROCEDURE Free2D*(): INTEGER;
  BEGIN RETURN OllGL7.Free2D()
  END Free2D;

  PROCEDURE Show*;
  BEGIN OllGL7.Show
  END Show;

END OllGL6.
