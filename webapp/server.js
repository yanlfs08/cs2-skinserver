require('dotenv').config();
const express  = require('express');
const session  = require('express-session');
const passport = require('passport');
const Steam    = require('passport-steam').Strategy;
const mysql    = require('mysql2/promise');
const path     = require('path');
const fs       = require('fs');

const app  = express();
const PORT = process.env.PORT || 3000;

// Caminho do admins.json do CSS# (montado via Docker volume)
const CSS_ADMINS_PATH = process.env.CSS_ADMINS_PATH || '/cs2-configs/admins.json';

// ─── Concede flag @wp/user ao SteamID no admins.json do CSS# ─────────────────
function grantSkinAccess(steamid) {
  try {
    let admins = {};
    if (fs.existsSync(CSS_ADMINS_PATH)) {
      admins = JSON.parse(fs.readFileSync(CSS_ADMINS_PATH, 'utf8'));
    }
    if (!admins[steamid]) {
      admins[steamid] = { identity: steamid, immunity: 0, flags: ['@wp/user'] };
      fs.writeFileSync(CSS_ADMINS_PATH, JSON.stringify(admins, null, 2));
      console.log(`[SkinAccess] Flag @wp/user concedida → ${steamid}`);
    }
  } catch (e) {
    // Não crítico — o site ainda funciona mesmo sem acesso ao admins.json
    console.warn(`[SkinAccess] Aviso: ${e.message}`);
  }
}

// ─── MySQL ────────────────────────────────────────────────────────────────────
let pool;
async function initDB() {
  let retries = 12;
  while (retries--) {
    try {
      pool = mysql.createPool({
        host:            process.env.MYSQL_HOST || 'mysql',
        port:            Number(process.env.MYSQL_PORT) || 3306,
        user:            process.env.MYSQL_USER,
        password:        process.env.MYSQL_PASSWORD,
        database:        process.env.MYSQL_DATABASE,
        waitForConnections: true,
        connectionLimit: 10,
      });
      await pool.query('SELECT 1');
      console.log('✅ MySQL conectado');
      return;
    } catch {
      console.log(`⏳ Aguardando MySQL... (${retries} tentativas)`);
      await new Promise(r => setTimeout(r, 5000));
    }
  }
  throw new Error('Não foi possível conectar ao MySQL após múltiplas tentativas');
}

// ─── Passport / Steam OpenID ──────────────────────────────────────────────────
passport.serializeUser((user, done) => done(null, user));
passport.deserializeUser((user, done) => done(null, user));

passport.use(new Steam(
  {
    returnURL: `${process.env.APP_URL}/auth/steam/return`,
    realm:     process.env.APP_URL,
    apiKey:    process.env.STEAM_API_KEY,
  },
  (_identifier, profile, done) => {
    done(null, {
      steamid:     profile.id,
      displayName: profile.displayName,
      avatar:      profile.photos?.[2]?.value || profile.photos?.[0]?.value || '',
    });
  }
));

// ─── Middlewares ──────────────────────────────────────────────────────────────
app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));
app.use(session({
  secret:            process.env.SESSION_SECRET || 'dev_secret_change_me',
  resave:            false,
  saveUninitialized: false,
  cookie:            { maxAge: 7 * 24 * 60 * 60 * 1000, sameSite: 'lax' },
}));
app.use(passport.initialize());
app.use(passport.session());

// ─── Helpers ──────────────────────────────────────────────────────────────────
const requireAuth = (req, res, next) =>
  req.isAuthenticated() ? next() : res.status(401).json({ error: 'Não autenticado' });

const ownsProfile = (req, res, next) =>
  req.user.steamid === req.params.steamid ? next()
    : res.status(403).json({ error: 'Acesso negado' });

// ─── Rotas de autenticação ────────────────────────────────────────────────────
app.get('/auth/steam', passport.authenticate('steam'));

app.get('/auth/steam/return',
  passport.authenticate('steam', { failureRedirect: '/' }),
  (req, res) => {
    // Concede acesso de skins automaticamente ao primeiro login
    grantSkinAccess(req.user.steamid);
    res.redirect('/');
  }
);

app.post('/auth/logout', (req, res) => req.logout(() => res.json({ ok: true })));

app.get('/api/me', (req, res) =>
  res.json(req.isAuthenticated() ? req.user : null)
);

// ─── API: skins ───────────────────────────────────────────────────────────────
app.get('/api/skins/:steamid', requireAuth, ownsProfile, async (req, res) => {
  try {
    const { steamid } = req.params;
    const [[skins], [knife], [gloves]] = await Promise.all([
      pool.query('SELECT * FROM wp_player_skins  WHERE steamid = ?', [steamid]),
      pool.query('SELECT * FROM wp_player_knife  WHERE steamid = ?', [steamid]),
      pool.query('SELECT * FROM wp_player_gloves WHERE steamid = ?', [steamid]),
    ]);
    res.json({ skins, knife: knife[0] || null, gloves: gloves[0] || null });
  } catch (e) {
    res.status(500).json({ error: 'Erro no banco de dados' });
  }
});

app.put('/api/skins/:steamid/weapon', requireAuth, ownsProfile, async (req, res) => {
  const { steamid } = req.params;
  const {
    weapon_defindex, weapon_paint_id = 0,
    weapon_wear = 0.0, weapon_seed = 0,
    weapon_stattrak = 0, weapon_nametag = '',
  } = req.body;
  if (weapon_defindex === undefined) return res.status(400).json({ error: 'weapon_defindex obrigatório' });
  try {
    await pool.query(
      `INSERT INTO wp_player_skins
         (steamid,weapon_defindex,weapon_paint_id,weapon_wear,weapon_seed,weapon_stattrak,weapon_stattrak_count,weapon_nametag)
       VALUES (?,?,?,?,?,?,0,?)
       ON DUPLICATE KEY UPDATE
         weapon_paint_id=VALUES(weapon_paint_id),weapon_wear=VALUES(weapon_wear),
         weapon_seed=VALUES(weapon_seed),weapon_stattrak=VALUES(weapon_stattrak),
         weapon_nametag=VALUES(weapon_nametag)`,
      [steamid, weapon_defindex, weapon_paint_id,
       Math.min(Math.max(parseFloat(weapon_wear), 0), 1),
       parseInt(weapon_seed), weapon_stattrak ? 1 : 0, weapon_nametag]
    );
    res.json({ ok: true });
  } catch (e) { res.status(500).json({ error: 'Erro ao salvar skin' }); }
});

app.put('/api/skins/:steamid/knife', requireAuth, ownsProfile, async (req, res) => {
  const { steamid } = req.params;
  const { knife } = req.body;
  if (!knife) return res.status(400).json({ error: 'knife obrigatório' });
  try {
    await pool.query(
      `INSERT INTO wp_player_knife (steamid,knife) VALUES (?,?)
       ON DUPLICATE KEY UPDATE knife=VALUES(knife)`,
      [steamid, knife]
    );
    res.json({ ok: true });
  } catch (e) { res.status(500).json({ error: 'Erro ao salvar faca' }); }
});

app.put('/api/skins/:steamid/gloves', requireAuth, ownsProfile, async (req, res) => {
  const { steamid } = req.params;
  const { weapon_defindex = 0, weapon_paint_id = 0, weapon_wear = 0, weapon_seed = 0 } = req.body;
  try {
    await pool.query(
      `INSERT INTO wp_player_gloves (steamid,weapon_defindex,weapon_paint_id,weapon_wear,weapon_seed)
       VALUES (?,?,?,?,?)
       ON DUPLICATE KEY UPDATE
         weapon_defindex=VALUES(weapon_defindex),weapon_paint_id=VALUES(weapon_paint_id),
         weapon_wear=VALUES(weapon_wear),weapon_seed=VALUES(weapon_seed)`,
      [steamid, weapon_defindex, weapon_paint_id,
       Math.min(Math.max(parseFloat(weapon_wear), 0), 1), parseInt(weapon_seed)]
    );
    res.json({ ok: true });
  } catch (e) { res.status(500).json({ error: 'Erro ao salvar luvas' }); }
});

app.delete('/api/skins/:steamid/weapon/:defindex', requireAuth, ownsProfile, async (req, res) => {
  const { steamid, defindex } = req.params;
  try {
    await pool.query('DELETE FROM wp_player_skins WHERE steamid=? AND weapon_defindex=?', [steamid, defindex]);
    res.json({ ok: true });
  } catch (e) { res.status(500).json({ error: 'Erro ao remover skin' }); }
});

app.delete('/api/skins/:steamid/reset', requireAuth, ownsProfile, async (req, res) => {
  const { steamid } = req.params;
  try {
    await Promise.all([
      pool.query('DELETE FROM wp_player_skins  WHERE steamid=?', [steamid]),
      pool.query('DELETE FROM wp_player_knife  WHERE steamid=?', [steamid]),
      pool.query('DELETE FROM wp_player_gloves WHERE steamid=?', [steamid]),
    ]);
    res.json({ ok: true });
  } catch (e) { res.status(500).json({ error: 'Erro ao resetar' }); }
});

// ─── SPA fallback ─────────────────────────────────────────────────────────────
app.get('*', (_req, res) => res.sendFile(path.join(__dirname, 'public', 'index.html')));

// ─── Start ────────────────────────────────────────────────────────────────────
initDB().then(() => {
  app.listen(PORT, () => console.log(`🎮 CS2 Skin Manager → porta ${PORT}`));
}).catch(e => { console.error('Falha ao iniciar:', e.message); process.exit(1); });
