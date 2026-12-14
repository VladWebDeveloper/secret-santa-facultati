# 🎁 Secret Santa Senat ASEM — 2026

Aplicație web pentru **Secret Santa exclusiv pentru membrii Senatului Studențesc ASEM**. Interfață în limba română, optimizată pentru mobil și desktop.

## Linkuri

- **Aplicație:** https://vladwebdeveloper.github.io/secret-santa-facultati/
- **Cod sursă:** https://github.com/VladWebDeveloper/secret-santa-facultati
- **Backend separat:** Supabase, proiect *Secret Santa Campus 2026* (referință `qzbovqkbjbvycxkoqsmd`).

**Notă despre adresă:** aplicația este găzduită independent prin GitHub Pages în organizația VladWebDeveloper. Adresa veche, https://alvitravel.md/secret-santa-facultati/, redirecționează către site-ul nou. Codul principal AlviTravel nu a fost modificat. La 10 decembrie 2026, backend-ul a fost înlocuit cu un proiect Supabase nou, fără migrarea datelor vechi, care nu erau accesibile.

## Ce poate face un membru al Senatului

1. Creează un cont cu email + parolă de cel puțin 8 caractere (sau se autentifică într-un cont existent).
2. Își completează numele, wishlistul și eventual cadourile de evitat. Înscrierea nu necesită cod de invitație; organizatorii verifică apartenența la Senat.
3. Poate edita datele până la închiderea înscrierilor; după închidere poate edita doar wishlistul.
4. După extragere, vede numai persoana extrasă și dorințele acesteia.
5. Poate marca acel cadou drept pregătit.

**Buget recomandat per cadou: aproximativ 300 MDL.**

Termenul de înscriere: **sâmbătă, 12 decembrie 2026, ora 23:00** (ora Chișinăului).

Schimbul de cadouri: **16 decembrie 2026, 13:00–16:00** (ora Chișinăului).

## Ce poate face un organizator

După crearea contului, organizatorul introduce **codul privat de organizator** în secțiunea „Contul meu”. Codul se distribuie privat și nu se publică pe site.

- Setează data, ora, locul de întâlnire și stadiul înscrierilor.
- Consultă lista participanților și exportă CSV.
- Elimină înscrieri greșite **numai înainte de închiderea înscrierilor**.
- Pornește extragerea **o singură dată**. Extragerea închide definitiv înscrierile.
- Urmărește câte cadouri au fost marcate pregătite.

## Reguli de repartizare

La extragere, fiecare membru devine o singură dată Secret Santa pentru un alt membru și primește o singură dată un cadou. Nu există autoatribuiri sau destinatari dublați. Toți participanții aparțin aceleiași organizații; repartizarea este aleatorie.

Extragerea este executată **atomic în PostgreSQL**, nu separat în fiecare browser. Numele persoanelor extrase sunt afișate individual, doar după finalizarea extragerii.

## Tehnologie și securitate

- **GitHub Pages:** interfață web statică (HTML, CSS, JavaScript).
- **Supabase Auth:** înregistrare și autentificare cu email + parolă.
- **PostgreSQL + Row Level Security (RLS):** studenții nu pot citi profilurile altor studenți; destinația se obține doar prin RPC-ul propriului cont. Adminii pot accesa lista participanților.
- **RPC-uri cu control de acces:** înscriere, extragere, revendicare rol de organizator, eliminare participanți.
- Codul de organizator este stocat în baza de date ca **hash SHA-256**; parola în clar nu se află în repository.
- Cheia Supabase din `config.js` este exclusiv **publishable**, intenționată pentru frontend; nu se publică niciodată o cheie secretă/service_role.

### Limitare importantă: verificarea emailului

Pentru ca înscrierea să funcționeze fără furnizor SMTP plătit/configurat, **Confirm email este dezactivat**. Posesia adresei de email **nu este verificată la înscriere**. Recuperarea parolei este asistată de organizator: participantul solicită resetarea cu emailul înscris, administratorul generează un link Supabase temporar și îl trimite exclusiv la adresa contului. Trimiterea emailului este manuală, până la configurarea unui furnizor SMTP. Organizatorul trebuie să verifice înscrierile înainte de extragere și să elimine intrările nevalide. Pentru evenimente instituționale mari se recomandă ulterior SMTP propriu + confirmare email sau login instituțional.

## Instalație și mentenanță

Structura:
- `index.html`, `styles.css`, `app.js`: frontend
- `config.js`: URL Supabase și publishable key
- `supabase/schema.sql`: schema, RLS, funcțiile de bază
- `supabase/organizer-tools.sql`: acces organizator și moderare (conține **doar hash-ul** codului privat)
- `supabase/event-schedule.sql`: configurează bugetul recomandat și intervalul de schimb al cadourilor.
- `supabase/senate-only.sql`: migrare obligatorie pentru ediția Senatului, fără cod de invitație.
- `demo.html`: versiune demonstrativă cu date fictive; nu se utilizează pentru înscrieri reale.
- `tests/draw.test.mjs`: teste ale algoritmului de repartizare

Pentru o nouă ediție, creează un nou eveniment / proiect; **nu reseta repartizările în timpul evenimentului**.

```bash
npm test
```

## Confidențialitate

Numele, emailurile și preferințele sunt date cu caracter personal. Coordonați informarea participanților, accesul organizatorilor, păstrarea și ștergerea lor conform regulilor aplicabile. Nu divulgați codul de organizator și nici exporturile CSV în spații publice.
