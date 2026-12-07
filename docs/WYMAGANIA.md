# Wymagania – Krasnale PWr

Gra przestrzenna o zbieraniu krasnali i podbijaniu PWR-u – projekt z przedmiotu *Mobilne systemy informatyczne*, Politechnika Wrocławska.

- **Status:** zaakceptowane przez zespół (7 grudnia 2026); zmiany zakresu wprowadzaj wyłącznie przez aktualizację tego dokumentu.
- **Źródła:** raport ze Sprintu 0 (`raporty/MSI_RAPORT_0.pdf`), raport ze Sprintu 1 wraz z makietami (`raporty/MSI_RAPORT_1.pdf`, źródła w `raporty/raport_sprint1_overleaf.zip`), harmonogram kursu (`wymagania/plan_projektu.md`).

**Jak czytać dokument**

- Numeracja FR1–FR6 pochodzi z raportu ze Sprintu 0 i nie jest zmieniana. Nowe grupy dostają kolejne numery (FR7, FR8), a wymagania szczegółowe – numery FRx.y i NFRx.y.
- Priorytety jak w raporcie ze Sprintu 0: wysoki / średni / niski.
- **Sprint** – sprint, w którym wymaganie ma zostać zrealizowane. Zapis „2 (UI), 3” oznacza ekran na danych przykładowych w Sprincie 2 i prawdziwe dane z serwera w Sprincie 3.
- **Źródło** – S0: raport ze Sprintu 0, S1: raport ze Sprintu 1 i makiety, P: nowa propozycja wymagająca akceptacji zespołu.

## 1. Cel i zakres

Mobilna gra terenowa na Androida. Gracz porusza się fizycznie po Wrocławiu i zbiera wrocławskie krasnale, zbliżając się do nich na określoną odległość, a następnie umieszcza je w budynkach kampusu PWr. Budynek kontroluje kierunek studiów, którego gracze umieścili w nim najwięcej krasnali; kierunki rywalizują o liczbę kontrolowanych budynków.

System składa się z aplikacji mobilnej (Flutter, Android), serwera API (Rust, Axum) i bazy danych przestrzennych (PostgreSQL + PostGIS) zasilanej zrzutem danych z OpenStreetMap (Overpass Turbo). Elementy poza zakresem wymienia sekcja 9.

## 2. Słownik pojęć

| Pojęcie | Znaczenie |
|---|---|
| Krasnal | Punkt na mapie odpowiadający jednemu z wrocławskich krasnali (dane z OpenStreetMap). |
| Zasięg zbierania | Największa odległość gracza od krasnala, z której można go zebrać (30 m). |
| Inwentarz | Krasnale zebrane przez gracza – dostępne i umieszczone w budynkach. |
| Krasnal dostępny | Zebrany krasnal, który nie został jeszcze umieszczony w budynku. |
| Budynek | Budynek kampusu PWr (obrys z OSM, kod np. C-13). W raporcie ze Sprintu 0 nazywany też sektorem. |
| Umieszczenie krasnala | Przekazanie dostępnego krasnala do budynku, w którym gracz się znajduje; zwiększa liczbę krasnali jego kierunku w tym budynku. |
| Kontrola budynku | Kierunek, do którego budynek należy według reguł z sekcji 4.2. Budynek bez krasnali jest wolny. |
| Kierunek | Kierunek studiów wybrany przez gracza przy pierwszym uruchomieniu – drużyna, dla której gracz przejmuje budynki. |
| UUID | Anonimowy identyfikator gracza generowany na urządzeniu. |
| Token dostępu | Sekret wydawany przez serwer przy rejestracji, potwierdzający, że żądanie wysyła właściciel danego UUID. |
| Przeskok | Zmiana pozycji niemożliwa fizycznie w zarejestrowanym czasie – oznaka podmiany lokalizacji. |

## 3. Użytkownicy

- **Gracz (anonimowy)** – jedyna rola w aplikacji. Nie zakłada konta i nie podaje danych osobowych: urządzenie generuje UUID, a gracz wybiera kierunek studiów. Jedna instalacja aplikacji to jeden gracz.
- **Zespół projektowy** – nie ma panelu administracyjnego w aplikacji; dane i parametry zmienia skryptami importu, migracjami i konfiguracją serwera.

## 4. Reguły gry

### 4.1 Parametry

Wartości są ustawiane w jednym miejscu konfiguracji serwera (NFR8.5). Aplikacja pobiera z serwera te, które wyświetla (np. zasięg zbierania).

| Parametr | Wartość | Źródło |
|---|---|---|
| Zasięg zbierania krasnala | 30 m | S1 (makieta „Szczegóły krasnala”) |
| Promień pobierania krasnali wokół gracza | 500 m | S0 (tabela ryzyk) |
| Tolerancja przy sprawdzaniu, czy gracz jest w budynku | 10 m od obrysu | P – GPS w budynkach jest niedokładny |
| Najgorsza dopuszczalna dokładność pozycji przy akcji | 50 m | P |
| Największa wiarygodna prędkość między pozycjami | 150 km/h | P |
| Blokada akcji po wykryciu przeskoku | 5 min | P |
| Największy dopuszczalny wiek odczytu pozycji przy akcji | 30 s | P |
| Wysyłanie pozycji do serwera | co 10 s, jeśli gracz przesunął się o co najmniej 10 m | P |
| Ponowne pobranie krasnali w okolicy | po przesunięciu się o co najmniej 100 m | P |
| Okres przechowywania historii pozycji | 24 h | P |
| Odświeżanie stanu kontroli budynków | co 60 s oraz po każdej akcji gracza | P |

### 4.2 Przejmowanie budynków (P – do zatwierdzenia w Sprincie 4)

Raport ze Sprintu 1 zakłada, że budynek kontroluje kierunek z największą liczbą umieszczonych krasnali, a dokładne zasady miały zostać ustalone w Sprincie 4. Poniższe doprecyzowanie jest zgodne z makietą ekranu budynku, na której przy stanie 6 : 4 brakuje 3 krasnali do przejęcia.

1. Budynek bez krasnali jest wolny.
2. Budynek kontroluje kierunek z największą liczbą umieszczonych w nim krasnali.
3. Przy remisie kontrolę zachowuje dotychczasowy kierunek – żeby przejąć budynek, trzeba mieć w nim więcej krasnali niż obecny lider.
4. Do przejęcia brakuje: (krasnale lidera) − (krasnale kierunku gracza) + 1.
5. Umieszczenie jest trwałe: krasnala nie można wycofać ani przenieść do innego budynku.
6. Liczba krasnali w budynku nie jest ograniczona.

### 4.3 Zbieranie krasnali

1. Krasnala można zebrać, jeśli pozycja gracza zweryfikowana przez serwer jest od niego oddalona co najwyżej o zasięg zbierania.
2. Każdy gracz może zebrać danego krasnala tylko raz; tego samego krasnala może zebrać dowolna liczba graczy.
3. Zebrany krasnal trafia do inwentarza jako dostępny.

## 5. Wymagania funkcjonalne

| ID | Wymaganie | Priorytet | Źródło |
|---|---|---|---|
| FR1 | Mapa z pozycją użytkownika, budynkami kampusu i krasnalami | wysoki | S0 |
| FR2 | Zbieranie krasnala po zbliżeniu się na odpowiednią odległość GPS | wysoki | S0 |
| FR3 | Przejmowanie budynków poprzez umieszczanie w nich krasnali | wysoki | S0 |
| FR4 | Wybór kierunku studiów i weryfikacja UUID (anonimowe konto i autoryzacja) | średni | S0 |
| FR5 | Inwentarz gracza z zebranymi krasnalami | średni | S0 |
| FR6 | Statystyki kontroli terytorium | niski | S0 |
| FR7 | Odczyt pozycji gracza i przesyłanie jej do serwera | wysoki | S0 (tabela źródeł danych) |
| FR8 | Import danych przestrzennych: krasnale, budynki, kierunki | wysoki | S0 (plan sprintów, podział pracy) |

### FR1. Mapa

Ekran główny gry (zakładka *Mapa*).

| ID | Wymaganie | Priorytet | Sprint | Źródło |
|---|---|---|---|---|
| FR1.1 | Mapa na kafelkach OpenStreetMap z przesuwaniem i przybliżaniem gestami. Po otwarciu jest wyśrodkowana na graczu, a bez znanej pozycji – na kampusie głównym PWr. | wysoki | 2 | S0, S1 |
| FR1.2 | Obrysy budynków kampusu z etykietą kodu budynku (np. C-13). | wysoki | 2 | S1 |
| FR1.3 | Kolor budynku zależy od kontroli: kierunek gracza – niebieski, inne kierunki – kolor kierunku, budynek wolny – szary z przerywaną krawędzią. Stan jest odświeżany zgodnie z sekcją 4.1. | wysoki | 4 | S1 |
| FR1.4 | Legenda kolorów: *Twój kierunek*, *Inne kierunki*, *Wolne*. | średni | 2 | S1 |
| FR1.5 | Pozycja gracza (niebieski punkt) z okręgiem zasięgu zbierania, aktualizowana na bieżąco. | wysoki | 3 | S1 |
| FR1.6 | Pinezki krasnali w promieniu 500 m od gracza, pobierane z serwera: złote – do zebrania, szare – już zebrane przez gracza. | wysoki | 3 | S0, S1 |
| FR1.7 | Przycisk wyśrodkowania mapy na pozycji gracza. | średni | 3 | S1 |
| FR1.8 | Górny pasek: kierunek gracza, liczba dostępnych krasnali, liczba budynków kontrolowanych przez kierunek gracza. | średni | 4 | S1 |
| FR1.9 | Gdy niezebrany krasnal jest w zasięgu, na dole mapy pojawia się karta z nazwą, odległością, opisem położenia i przyciskiem *Zbierz* (przy kilku krasnalach – z najbliższym). | wysoki | 4 | S1 |
| FR1.10 | Dotknięcie pinezki otwiera szczegóły krasnala, a dotknięcie budynku – ekran budynku. | wysoki | 2 | S1 |
| FR1.11 | Grupowanie (klasteryzacja) pinezek, gdy w widoku jest ich dużo (np. na Starym Mieście). | średni | 6 | S0 |

Kryteria akceptacji:

- Po wejściu w zasięg krasnala karta z przyciskiem *Zbierz* pojawia się najpóźniej przy kolejnej aktualizacji pozycji.
- Gdy inny kierunek przejmie budynek, jego kolor na mapie zmienia się najpóźniej po 60 s.
- Bez zgody na lokalizację mapa pokazuje kampus i budynki, ale nie pokazuje pozycji gracza, krasnali ani karty zbierania.

### FR2. Zbieranie krasnali

Ekrany *Mapa* (karta zbierania) i *Szczegóły krasnala*.

| ID | Wymaganie | Priorytet | Sprint | Źródło |
|---|---|---|---|---|
| FR2.1 | Ekran szczegółów: ilustracja, nazwa, opis położenia (najbliższy budynek kampusu, jeśli jest w pobliżu, lub opis z danych OSM), odległość od gracza, zasięg zbierania i liczba graczy, którzy zebrali krasnala. | wysoki | 2 (UI), 3 | S1 |
| FR2.2 | Status krasnala: „W zasięgu · N m”, „Poza zasięgiem · N m” albo „Zebrany”; oznaczenie „Nowy”, jeśli gracz jeszcze go nie zebrał. | średni | 4 | S1, P |
| FR2.3 | Przycisk *Zbierz krasnala* jest aktywny tylko wtedy, gdy według bieżącej pozycji krasnal jest w zasięgu. Przy zebranym krasnalu przycisku nie ma. | wysoki | 4 | P |
| FR2.4 | Żądanie zebrania zawiera bieżącą pozycję (szerokość i długość geograficzną, dokładność, wiek odczytu). Serwer zatwierdza je tylko wtedy, gdy odległość od krasnala nie przekracza zasięgu, a pozycja przechodzi weryfikację z NFR2. | wysoki | 4 | S1 |
| FR2.5 | Ponowna próba zebrania tego samego krasnala nie tworzy duplikatu; gracz widzi komunikat, że krasnal jest już w inwentarzu. | wysoki | 4 | S1 |
| FR2.6 | Po zebraniu krasnal pojawia się w inwentarzu jako dostępny, jego pinezka staje się szara, licznik w górnym pasku rośnie, a gracz widzi potwierdzenie. | wysoki | 4 | P |
| FR2.7 | Gdy serwer odrzuci żądanie (za daleko, niewiarygodna pozycja, blokada po przeskoku), gracz widzi komunikat z przyczyną, a stan gry się nie zmienia. | wysoki | 4 | P |

Kryteria akceptacji:

- Zebranie z odległości 31 m (według serwera) jest odrzucane, z 29 m – przyjmowane.
- Dwa szybkie dotknięcia *Zbierz* dają jeden wpis w inwentarzu.
- Żądanie wysłane z pominięciem aplikacji (np. narzędziem HTTP) z pozycją daleko od krasnala jest odrzucane.

### FR3. Przejmowanie budynków

Ekran *Budynek*.

| ID | Wymaganie | Priorytet | Sprint | Źródło |
|---|---|---|---|---|
| FR3.1 | Ekran budynku: podgląd obrysu na mapie, kod budynku, kierunek kontrolujący albo informacja, że budynek jest wolny. | wysoki | 2 (UI), 3 | S1 |
| FR3.2 | Liczba krasnali umieszczonych w budynku przez poszczególne kierunki, z paskami proporcjonalnymi do lidera; kierunek gracza jest wyróżniony. | wysoki | 4 | S1 |
| FR3.3 | Oznaczenie „Jesteś w budynku”, gdy pozycja gracza mieści się w obrysie (z tolerancją z sekcji 4.1). | wysoki | 4 | S1 |
| FR3.4 | Podpowiedź, ilu krasnali brakuje kierunkowi gracza do przejęcia budynku, albo informacja, że jego kierunek kontroluje budynek (z przewagą N krasnali). | średni | 4 | S1 |
| FR3.5 | Przycisk *Umieść krasnala · masz N*, aktywny, gdy gracz jest w budynku i ma dostępne krasnale. Jedno dotknięcie umieszcza jednego krasnala – najdawniej zebranego z dostępnych. | wysoki | 4 | S1, P |
| FR3.6 | Serwer zatwierdza umieszczenie tylko wtedy, gdy gracz ma dostępnego krasnala, a jego pozycja mieści się w obrysie budynku (z tolerancją) i przechodzi weryfikację z NFR2. | wysoki | 4 | S0, S1 |
| FR3.7 | Po umieszczeniu serwer przelicza kontrolę według sekcji 4.2 i zwraca nowy stan; ekran budynku, kolor budynku na mapie i liczniki się odświeżają. | wysoki | 4 | S1 |
| FR3.8 | Ekran budynku otwiera się z mapy (dotknięcie obrysu) i z inwentarza (krasnal umieszczony w budynku). | średni | 2 | S1 |
| FR3.9 | Wybór konkretnego krasnala do umieszczenia z listy dostępnych. | niski | 6 | P |

Kryteria akceptacji:

- Przy stanie 6 (lider) : 4 (kierunek gracza) ekran pokazuje „Umieść jeszcze 3 krasnale, aby przejąć budynek”; po trzecim umieszczeniu budynek zmienia kolor na niebieski u gracza i na kolor jego kierunku u pozostałych graczy.
- Żądanie umieszczenia z pozycji poza budynkiem (poza tolerancją) jest odrzucane przez serwer, nawet jeśli wyśle je zmodyfikowana aplikacja.

### FR4. Anonimowe konto, wybór kierunku i autoryzacja

Ekran *Wybór kierunku* (pierwsze uruchomienie) oraz komunikacja z serwerem.

| ID | Wymaganie | Priorytet | Sprint | Źródło |
|---|---|---|---|---|
| FR4.1 | Przy pierwszym uruchomieniu aplikacja generuje UUID (wersja 4) i zapisuje go trwale na urządzeniu. | średni | 2 | S0 |
| FR4.2 | Lista kierunków z kolorem i liczbą graczy; domyślnie widoczne są najliczniejsze, pozostałe po dotknięciu *Pokaż wszystkie kierunki*. | średni | 2 (UI), 3 | S1 |
| FR4.3 | Na ekranie widać skrócony UUID oraz informację, że gra jest anonimowa i że po dołączeniu aplikacja poprosi o dostęp do lokalizacji. | średni | 2 | S1 |
| FR4.4 | *Dołącz do gry* rejestruje gracza na serwerze (UUID i kierunek). | średni | 3 | S0 |
| FR4.5 | Wyboru kierunku nie można zmienić: aplikacja uprzedza o tym przed dołączeniem, a serwer nie udostępnia zmiany kierunku. | średni | 3 | S1 |
| FR4.6 | Przy rejestracji serwer wydaje token dostępu, który aplikacja przechowuje w zaszyfrowanym magazynie urządzenia. Do Sprintu 5 gracz jest identyfikowany samym UUID. | średni | 5 | P |
| FR4.7 | Każde żądanie dotyczące gry zawiera token; serwer sprawdza, że UUID jest zarejestrowany i token do niego pasuje. Brak lub błędny token kończy się odpowiedzią 401. | wysoki | 5 | S0, P |
| FR4.8 | Kolejne uruchomienia otwierają od razu mapę. Jeśli serwer nie rozpoznaje gracza (np. po wyczyszczeniu bazy), aplikacja wraca do wyboru kierunku. | średni | 2, 5 | S1, P |
| FR4.9 | Po dołączeniu aplikacja prosi o dostęp do dokładnej lokalizacji podczas używania aplikacji. Po odmowie wyjaśnia, do czego lokalizacja jest potrzebna, i pozwala ponowić prośbę lub otworzyć ustawienia systemu. | wysoki | 3 | S1, P |

Kryteria akceptacji:

- Żądanie do dowolnego endpointu gry bez tokenu lub z tokenem innego gracza kończy się odpowiedzią 401.
- Ponowna rejestracja istniejącego UUID z innym kierunkiem jest odrzucana.

### FR5. Inwentarz

Zakładka *Inwentarz*.

| ID | Wymaganie | Priorytet | Sprint | Źródło |
|---|---|---|---|---|
| FR5.1 | Podsumowanie: liczba krasnali dostępnych, umieszczonych w budynkach i zebranych łącznie. | średni | 2 (UI), 5 | S1 |
| FR5.2 | Siatka krasnali w trzech kolumnach z filtrami *Wszystkie / Dostępne / W budynkach*. | średni | 2 (UI), 5 | S1 |
| FR5.3 | Krasnal dostępny ma etykietę „dostępny”, a umieszczony – ikonę budynku i kod budynku („w C-13”). | średni | 2 (UI), 5 | S1 |
| FR5.4 | Dotknięcie krasnala umieszczonego w budynku otwiera ekran budynku, a dostępnego – szczegóły krasnala. | średni | 5 | S1, P |
| FR5.5 | Pusty inwentarz zachęca do szukania krasnali na mapie. | niski | 6 | P |

Kryteria akceptacji:

- Liczba dostępnych krasnali w inwentarzu jest równa licznikowi w górnym pasku mapy i liczbie na przycisku *Umieść krasnala*.

### FR6. Statystyki terytorium

Zakładka *Statystyki*.

| ID | Wymaganie | Priorytet | Sprint | Źródło |
|---|---|---|---|---|
| FR6.1 | Pasek udziału kierunków w kontroli budynków kampusu (kolory kierunków, szary – budynki wolne) z łączną liczbą budynków. | niski | 2 (UI), 5 | S1 |
| FR6.2 | Ranking kierunków według liczby kontrolowanych budynków (przy remisie decyduje liczba krasnali w budynkach), z liczbą krasnali w budynkach przy każdym kierunku; kierunek gracza jest wyróżniony. | niski | 2 (UI), 5 | S1, P |
| FR6.3 | Wkład gracza: liczba krasnali umieszczonych przez gracza na tle wszystkich krasnali umieszczonych przez jego kierunek. | niski | 2 (UI), 5 | S1 |

Kryteria akceptacji:

- Suma budynków na pasku udziału (razem z wolnymi) jest równa liczbie budynków kampusu w bazie.

### FR7. Pozycja gracza

| ID | Wymaganie | Priorytet | Sprint | Źródło |
|---|---|---|---|---|
| FR7.1 | Aplikacja odczytuje pozycję GPS tylko na pierwszym planie, jako strumień z filtrem odległości. | wysoki | 3 | S0 |
| FR7.2 | Aplikacja przesyła pozycję do serwera zgodnie z parametrami z sekcji 4.1: szerokość i długość geograficzną, dokładność, wiek odczytu oraz flagę pozycji pozorowanej (mock location). | wysoki | 3 | S0 |
| FR7.3 | Serwer zapisuje historię pozycji gracza na potrzeby weryfikacji ruchu (NFR2.2) i usuwa wpisy starsze niż okres przechowywania. | wysoki | 3 | S0 |
| FR7.4 | Aplikacja ponownie pobiera krasnale w okolicy po przesunięciu się gracza o odległość z sekcji 4.1. | średni | 3 | P |

Kryteria akceptacji:

- Podczas marszu aplikacja wysyła pozycję nie częściej niż co 10 s; po przejściu aplikacji w tło wysyłanie ustaje.

### FR8. Import danych przestrzennych

| ID | Wymaganie | Priorytet | Sprint | Źródło |
|---|---|---|---|---|
| FR8.1 | Zapytanie Overpass QL pobierające lokalizacje krasnali we Wrocławiu, zapisane w repozytorium razem z wynikiem w formacie GeoJSON (zrzut danych). | wysoki | 2 | S0 |
| FR8.2 | Zapytanie Overpass QL pobierające obrysy budynków kampusu PWr wraz z kodem budynku, zapisane jak wyżej. | wysoki | 2 | S0 |
| FR8.3 | Narzędzie importujące oba zrzuty do PostGIS; ponowny import aktualizuje rekordy (klucz: identyfikator OSM) zamiast je duplikować. | wysoki | 2 | S0, P |
| FR8.4 | Słownik kierunków (nazwa, skrót, kolor) wczytywany przy tworzeniu bazy. | średni | 2 | P |
| FR8.5 | Testowe krasnale na terenie kampusu, dostępne tylko w trybie deweloperskim (NFR9.5) – do testów i prezentacji. | średni | 4 | P |

Kryteria akceptacji:

- Po imporcie baza zawiera krasnale z nazwami i budynki z kodami; ponowny import nie zmienia liczby rekordów.

## 6. Wymagania niefunkcjonalne

### NFR1. Platforma i technologie

| ID | Wymaganie | Priorytet | Od sprintu | Źródło |
|---|---|---|---|---|
| NFR1.1 | Aplikacja na Androida 8.0 (API 26) lub nowszego, w orientacji pionowej. | wysoki | 2 | S0, P |
| NFR1.2 | Aplikacja we Flutterze (Dart, Material 3), serwer w Rust z Axum, baza PostgreSQL z PostGIS. | wysoki | 2 | S0 |
| NFR1.3 | Komunikacja przez REST/JSON; API wersjonowane prefiksem `/api/v1`; w środowisku demonstracyjnym HTTPS. | wysoki | 3 | P |
| NFR1.4 | Interfejs w języku polskim. | wysoki | 2 | S1 |
| NFR1.5 | Testy na emulatorze Androida i na co najmniej jednym telefonie z GPS. | średni | 3 | P |

### NFR2. Bezpieczeństwo i ochrona przed oszustwami

| ID | Wymaganie | Priorytet | Od sprintu | Źródło |
|---|---|---|---|---|
| NFR2.1 | Serwer jest jedynym źródłem prawdy: zebranie krasnala, umieszczenie go w budynku i przejęcie budynku są weryfikowane wyłącznie po stronie serwera. Aplikacja wysyła tylko żądania z pozycją i wyświetla stan zwrócony przez serwer. | wysoki | 3 | S0 |
| NFR2.2 | Walidacja przeskoków: serwer porównuje pozycję z poprzednią i odrzuca akcję, jeśli prędkość wynikająca z przemieszczenia (pomniejszonego o dokładność obu odczytów) w czasie między ich otrzymaniem przekracza próg z sekcji 4.1. Po wykryciu przeskoku akcje gracza są blokowane na czas z sekcji 4.1. | wysoki | 4 | S0 |
| NFR2.3 | Przy akcjach serwer odrzuca pozycje o dokładności gorszej niż próg, oznaczone przez Androida jako pozorowane oraz odczyty starsze niż próg. Serwer nie polega na zegarze telefonu: wiek odczytu liczy aplikacja, a czas zdarzeń – serwer. | wysoki | 4 | P |
| NFR2.4 | Token dostępu jest losowy (co najmniej 128 bitów), w bazie przechowywany wyłącznie jako skrót kryptograficzny, a na urządzeniu – w magazynie szyfrowanym kluczem z Android Keystore. | wysoki | 5 | P |
| NFR2.5 | Serwer waliduje wszystkie dane wejściowe (zakresy współrzędnych, format UUID, identyfikatory) i używa wyłącznie zapytań parametryzowanych. | wysoki | 3 | P |
| NFR2.6 | Limit liczby żądań: akcje gry ograniczone na gracza (np. 1 na sekundę), rejestracja – na adres IP. | średni | 6 | P |
| NFR2.7 | Sekrety (np. hasło bazy) tylko w zmiennych środowiskowych, nigdy w repozytorium. | wysoki | 2 | P |

### NFR3. Wydajność i skalowalność

| ID | Wymaganie | Priorytet | Od sprintu | Źródło |
|---|---|---|---|---|
| NFR3.1 | Zapytania przestrzenne (krasnale w promieniu, pozycja w obrysie budynku) korzystają z indeksów GiST. | wysoki | 2 | S0, P |
| NFR3.2 | Czas odpowiedzi API (95. percentyl) do 300 ms dla pobrania krasnali w okolicy i akcji gry przy 100 aktywnych graczach. | średni | 6 | P |
| NFR3.3 | Płynne przesuwanie i przybliżanie mapy (cel: 60 klatek na sekundę) dzięki pobieraniu tylko okolicy gracza i klasteryzacji pinezek. | średni | 6 | S0 |
| NFR3.4 | Obrysy budynków są pobierane raz i zapamiętywane w aplikacji; okresowo odświeżany jest tylko stan kontroli. | średni | 4 | P |
| NFR3.5 | Uruchomienie aplikacji do widocznej mapy w ciągu 3 s na telefonie średniej klasy. | niski | 6 | P |
| NFR3.6 | System obsługuje co najmniej 1000 zarejestrowanych graczy, kilkaset krasnali i kilkadziesiąt budynków na jednym serwerze. | średni | 6 | P |

### NFR4. Niezawodność i spójność danych

| ID | Wymaganie | Priorytet | Od sprintu | Źródło |
|---|---|---|---|---|
| NFR4.1 | Powtórzone żądania nie psują stanu gry: para (gracz, krasnal) jest unikalna w bazie, a ponowne zebranie zwraca konflikt (409). | wysoki | 4 | P |
| NFR4.2 | Umieszczenie krasnala i przeliczenie kontroli budynku odbywają się w jednej transakcji; równoczesne umieszczenia przez różnych graczy dają spójne liczniki. | wysoki | 4 | P |
| NFR4.3 | Bez sieci aplikacja się nie zawiesza: pokazuje komunikat i ostatnio pobrane dane, a odczyty ponawia automatycznie. Akcje gry wymagają połączenia. | wysoki | 6 | P |
| NFR4.4 | Przy wyłączonym GPS lub braku uprawnień aplikacja pokazuje komunikat z instrukcją, a mapa działa w trybie podglądu bez akcji. | wysoki | 3 | P |
| NFR4.5 | Serwer udostępnia endpoint stanu (`/health`); dane bazy przetrwają restart kontenerów (trwały wolumen). | średni | 3 | P |
| NFR4.6 | Błędy serwera mają jednolity format JSON (kod błędu i opis), który aplikacja zamienia na komunikaty po polsku. | średni | 3 | P |

### NFR5. Prywatność

| ID | Wymaganie | Priorytet | Od sprintu | Źródło |
|---|---|---|---|---|
| NFR5.1 | Gra nie zbiera danych osobowych: przechowuje tylko UUID, kierunek, postęp gry i historię pozycji. | wysoki | 3 | S0 |
| NFR5.2 | Historia pozycji służy wyłącznie weryfikacji ruchu, jest usuwana po okresie przechowywania i nie jest udostępniana innym graczom; aplikacja nie pokazuje pozycji innych graczy. | wysoki | 3 | P |
| NFR5.3 | Lokalizacja tylko podczas używania aplikacji – bez uprawnienia do lokalizacji w tle. | wysoki | 3 | P |
| NFR5.4 | Przed prośbą o uprawnienie aplikacja wyjaśnia, do czego służy lokalizacja. | średni | 2 | S1 |

### NFR6. Użyteczność i dostępność

| ID | Wymaganie | Priorytet | Od sprintu | Źródło |
|---|---|---|---|---|
| NFR6.1 | Wygląd i nawigacja zgodne z makietami ze Sprintu 1: dolny pasek z zakładkami *Mapa*, *Inwentarz*, *Statystyki*; szczegóły krasnala i budynku jako ekrany podrzędne. | wysoki | 2 | S1 |
| NFR6.2 | Spójne kolory: kierunek gracza zawsze niebieski, budynki wolne szare z przerywaną krawędzią, krasnale do zebrania złote, zebrane szare. Kolory pozostałych kierunków nie mogą być niebieskie. | wysoki | 2 | S1, P |
| NFR6.3 | Informacja nie jest przekazywana wyłącznie kolorem (etykiety budynków, napisy statusu, legenda). | średni | 6 | P |
| NFR6.4 | Elementy dotykowe mają co najmniej 48 × 48 dp, a kontrast tekstu co najmniej 4,5 : 1 (WCAG AA). | średni | 6 | P |
| NFR6.5 | Każda akcja daje informację zwrotną: wskaźnik ładowania w trakcie i komunikat o wyniku. | wysoki | 4 | P |
| NFR6.6 | Od pierwszego uruchomienia do rozpoczęcia gry wystarczą trzy kroki: wybór kierunku, *Dołącz do gry*, zgoda na lokalizację. | średni | 3 | S1 |

### NFR7. Zużycie energii i transferu

| ID | Wymaganie | Priorytet | Od sprintu | Źródło |
|---|---|---|---|---|
| NFR7.1 | Odczyt GPS z filtrem odległości (np. 5 m), wstrzymywany, gdy aplikacja przechodzi w tło. | średni | 3 | P |
| NFR7.2 | Krasnale pobierane tylko dla okolicy gracza i ponownie dopiero po przemieszczeniu się; kafelki mapy buforowane. | średni | 3 | S0, P |

### NFR8. Utrzymywalność i jakość kodu

| ID | Wymaganie | Priorytet | Od sprintu | Źródło |
|---|---|---|---|---|
| NFR8.1 | Kod w Git: aplikacja i serwer w osobnych katalogach, opisowe commity, tag `sprint-N` na koniec każdego sprintu. | wysoki | 2 | P |
| NFR8.2 | Formatowanie i analiza statyczna bez ostrzeżeń: `dart format` i `flutter analyze`, `cargo fmt` i `cargo clippy`. | średni | 2 | P |
| NFR8.3 | Testy jednostkowe reguł gry (zasięg, przejęcie, walidacja przeskoków), testy integracyjne endpointów na bazie z PostGIS i testy widgetów kluczowych ekranów. | wysoki | 4 | P |
| NFR8.4 | Schemat bazy zmieniany wyłącznie wersjonowanymi migracjami. | wysoki | 2 | P |
| NFR8.5 | Parametry gry z sekcji 4.1 w jednym miejscu konfiguracji serwera. | średni | 4 | P |
| NFR8.6 | Aktualna dokumentacja: ten plik, opis API (`docs/API.md`) od Sprintu 3 i raport w LaTeX po każdym sprincie. | średni | 2 | P |
| NFR8.7 | Automatyczne sprawdzanie w GitHub Actions: analiza statyczna i testy przy każdym pushu. | niski | 6 | P |

### NFR9. Uruchamianie i wdrożenie

| ID | Wymaganie | Priorytet | Od sprintu | Źródło |
|---|---|---|---|---|
| NFR9.1 | Baza i serwer uruchamiane jednym poleceniem `docker compose up` (baza na obrazie `postgis/postgis`). | wysoki | 2 | P |
| NFR9.2 | Konfiguracja serwera przez zmienne środowiskowe, z przykładowymi wartościami w `.env.example`. | wysoki | 3 | P |
| NFR9.3 | Adres API ustawiany przy budowaniu aplikacji (`--dart-define`); domyślnie adres komputera widziany z emulatora (`10.0.2.2`). | średni | 3 | P |
| NFR9.4 | Aplikacja budowana do pliku APK na potrzeby prezentacji. | średni | 6 | P |
| NFR9.5 | Tryb deweloperski serwera (domyślnie wyłączony): wyłącza walidację przeskoków, akceptuje pozycje pozorowane i włącza testowe krasnale na kampusie (FR8.5). Potrzebny do testów na emulatorze i prezentacji w sali. | średni | 4 | P |

### NFR10. Licencje i zgodność

| ID | Wymaganie | Priorytet | Od sprintu | Źródło |
|---|---|---|---|---|
| NFR10.1 | Na mapie widoczna atrybucja „© OpenStreetMap contributors”; dane OSM są na licencji ODbL. | wysoki | 2 | P |
| NFR10.2 | Zgodność z zasadami korzystania z kafelków OSM (identyfikujący User-Agent, brak masowego pobierania); adres serwera kafelków konfigurowalny. | wysoki | 2 | P |
| NFR10.3 | Ilustracje krasnali własne lub na wolnej licencji. | średni | 2 | P |

## 7. Ekrany a wymagania

Rozszerzenie tabeli z raportu ze Sprintu 1.

| Ekran | Zakres | Wymagania |
|---|---|---|
| Wybór kierunku | anonimowy UUID, wybór kierunku, informacja o lokalizacji | FR4 |
| Mapa | pozycja gracza, budynki kampusu, krasnale w okolicy, karta zbierania | FR1, FR2, FR7 |
| Szczegóły krasnala | informacje o krasnalu, zbieranie | FR2 |
| Inwentarz | krasnale dostępne i umieszczone w budynkach | FR5 |
| Budynek | stan kontroli budynku, umieszczanie krasnali | FR3 |
| Statystyki | kontrola terytorium przez kierunki | FR6 |
| bez ekranu (serwer i narzędzia) | import danych, weryfikacja ruchu, autoryzacja | FR4, FR7, FR8, NFR2 |

## 8. Wymagania w sprintach

| Sprint | Tygodnie | Zakres wg harmonogramu kursu | Wymagania |
|---|---|---|---|
| 2 | 5–6 | podstawowy interfejs, nawigacja, model danych | FR1.1, FR1.2, FR1.4, FR1.10, FR3.8, FR4.1–FR4.3, ekrany z FR2–FR6 na danych przykładowych, FR8.1–FR8.4; NFR1.1, NFR1.2, NFR1.4, NFR2.7, NFR3.1, NFR5.4, NFR6.1, NFR6.2, NFR8.1, NFR8.2, NFR8.4, NFR8.6, NFR9.1, NFR10 |
| 3 | 7–8 | backend, komunikacja API | FR1.5–FR1.7, FR2.1, FR3.1, FR4.2, FR4.4, FR4.5, FR4.9, FR7; NFR1.3, NFR1.5, NFR2.1, NFR2.5, NFR4.4–NFR4.6, NFR5.1–NFR5.3, NFR6.6, NFR7, NFR9.2, NFR9.3 |
| 4 | 9–10 | logika biznesowa, integracja frontend–backend | FR1.3, FR1.8, FR1.9, FR2.2–FR2.7, FR3.2–FR3.7, FR8.5; NFR2.2, NFR2.3, NFR3.4, NFR4.1, NFR4.2, NFR6.5, NFR8.3, NFR8.5, NFR9.5 |
| 5 | 11–12 | autoryzacja użytkownika, rozwój funkcjonalności | FR4.6–FR4.8, FR5.1–FR5.4, FR6; NFR2.4 |
| 6 | 13–14 | optymalizacja, UX/UI, testy i stabilizacja | FR1.11, FR3.9, FR5.5; NFR2.6, NFR3.2, NFR3.3, NFR3.5, NFR3.6, NFR4.3, NFR6.3, NFR6.4, NFR8.3 (uzupełnienie), NFR8.7, NFR9.4 |

## 9. Poza zakresem

- Wersja na iOS, tablety, orientacja pozioma.
- Konta z e-mailem lub hasłem, logowanie przez Google, przenoszenie konta na inny telefon. Po reinstalacji aplikacji gracz zaczyna od nowa – to świadomy koszt anonimowości.
- Zmiana kierunku po dołączeniu.
- Lokalizacja w tle i powiadomienia push.
- Tryb offline z kolejkowaniem akcji.
- Czat, znajomi, indywidualny ranking graczy (jest tylko ranking kierunków i wkład gracza).
- Panel administratora w aplikacji.
- Wycofywanie i przenoszenie umieszczonych krasnali (sekcja 4.2).
- Bieżąca synchronizacja z OpenStreetMap – krasnale i budynki to zrzut importowany ręcznie.

## 10. Otwarte kwestie

1. **Zamknięte (7.12.2026):** zasady przejmowania z sekcji 4.2 – przyjęte przez zespół; implementacja w Sprincie 4.
2. **Częściowo zamknięte:** sześć kierunków i kolory są w migracji `database/migrations/0002_majors.sql` (m.in. Informatyka stosowana `#DB2777`). Kolor gracza w UI pozostaje zawsze niebieski (`#2F6FED`), niezależnie od kierunku.
3. **Zamknięte (Sprint 2):** import obejmuje kampus główny PWr, czyli obszary uczelni z `short_name=PWr` w OSM (Wybrzeże Wyspiańskiego, pl. Grunwaldzki) – 50 budynków z kodem PWr (`database/overpass/budynki_pwr.overpassql`).
4. **Zamknięte (Sprint 2):** krasnale to węzły OSM z `artwork_type=dwarf` i nazwą w granicach Wrocławia (`database/overpass/krasnale.overpassql`); w zrzucie i w bazie jest ich 700.
5. **Zamknięte (7.12.2026):** od Sprintu 5 nagłówek `Authorization: Bearer <token>`; w Sprintach 3–4 wystarczy `X-Player-Id`.
6. Progi weryfikacji ruchu z sekcji 4.1 – do kalibracji po testach w terenie (Sprint 4).
7. Miejsce uruchomienia serwera na prezentację (komputer zespołu, serwer uczelniany, VPS).
