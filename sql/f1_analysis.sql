
--Prikazati SQL upit kojim se iz odabranog skupa podataka izdvajaju prvih ili poslednjih N torki (2p)


SELECT TOP 3 d.ForeName, d.Surname, ra.Name, r.position, 
CASE WHEN r.position != 1 THEN CONCAT('+',r.time)
ELSE r.time	
END AS Time
FROM Results r JOIN Drivers d ON (r.driverId = d.driverId) JOIN Races ra ON (r.raceId = ra.raceId)
WHERE r.position IS NOT NULL AND ra.raceId = 5
ORDER BY position;

SELECT TOP 3 d.ForeName, d.Surname, ra.Name, r.position
FROM Results r JOIN Drivers d ON (r.driverId = d.driverId) JOIN Races ra ON (r.raceId = ra.raceId)
WHERE r.position IS NOT NULL AND ra.raceId = 5
ORDER BY position DESC;
 

--Rad sa dve ili više tabela korišćenjem različitih tipova spajanja tabela. Minimalno dva tipa spajanja
--tabela moraju biti primenjena u istim ili različitim upitima (3p)


-- Vozaci koji su osvojili neki sampionat sezone 2010

SELECT drivers.driverRef, drivers.number, drivers.nationality, results.fastestLapTime,constructors.constructorRef, results.position,races.year,
circuits.name as [circuit name],circuits.location, races.name as [race name]
FROM drivers LEFT JOIN results ON (drivers.driverId = results.driverId AND results.position = 1)
LEFT JOIN constructors ON (results.constructorId = constructors.constructorId)
INNER JOIN races ON (results.raceId = races.raceId)
INNER JOIN seasons ON (races.year = seasons.year)
RIGHT JOIN circuits ON (races.circuitId = circuits.circuitId)
WHERE seasons.year = 2010;


/*Prikazati SQL upit koji obuhvata filtriranje podataka nad pojedinačnim ili agregiranim vrednostima
(3p).*/

/*Vozaci
koji su osvojili podijum na stazama, gdje je njihov tim te sezone bio van top 5 po ukupnim bodovima, za sezonu 2008 */


SELECT d.driverRef, d.number, d.forename, d.surname, d.nationality, 
       c.name as [constructor], r.name as [race], rs.position as [position race]
FROM drivers d JOIN results rs ON d.driverId = rs.driverId 
JOIN constructors c ON rs.constructorId = c.constructorId
JOIN races r ON rs.raceId = r.raceId
WHERE rs.position <= 3 AND r.year = 2008
  AND rs.constructorId NOT IN 
(SELECT cs.constructorId
 FROM constructor_standings cs 
 JOIN constructors c2 ON cs.constructorId = c2.constructorId  
 JOIN races r2 ON cs.raceId = r2.raceId                      
 WHERE r2.year = 2008                                        
   AND r2.round = (
   SELECT MAX(round) FROM races WHERE year = 2008)
   AND cs.position <= 5
);




-- Top 3 tima po svakoj sezoni

SELECT c.Name, cs.position, cs.points, cs.wins, r.year as [season]
FROM constructor_standings cs JOIN constructors c ON (cs.constructorId = c.constructorId)
JOIN races r ON (cs.raceId = r.raceId)
WHERE r.round = (
	SELECT MAX(r2.round)
	FROM races r2
	WHERE r2.year = r.year) AND cs.position<=3
ORDER BY r.year DESC,cs.position;


/*Primena jedne distributivne i jedne algebarske funkcije u kontekstu analize izabranog skupa
podataka (2p + 2p).*/

--Vozaci koji su tokom karijere vozili najmanje 80 trka, imaju prosečan završni plasman 7. mesto ili gori


	 
SELECT d.driverRef,CONCAT(d.forename,CONCAT(' ',d.surname)) as [Full name], d.dob, d.nationality,res.[Total races], res.[Avg position]
FROM drivers d JOIN (
	SELECT d.driverId, COUNT(d.driverId) as [Total races], AVG(ds.position) as [Avg position]
	FROM results r JOIN drivers d ON (r.driverId = d.driverId) 
	JOIN driver_standings ds ON (d.driverId = ds.driverId AND r.raceId = ds.raceId)
	GROUP BY d.driverId
	HAVING COUNT(*) >= 80 AND AVG(ds.position) >= 7) as res ON d.driverId = res.driverId;





/*Primena dve holističke funkcije u kontekstu analize izabranog skupa podataka i interpretacija
rezultata (3p + 3p).*/

/*Za svaku stazu izračunati prosečan broj odustajanja po trci, NTILE(4) da se staze podele na 
četiri grupe po opasnosti, a sa CUME_DIST() za svaku stazu odrediti koliki procenat staza ima manji ili jednak prosečan broj DNF‑ova.*/



SELECT c.circuitId,c.name,  AVG(dnf.[Number of dnf]) as [AVG dnf],
NTILE(4) OVER (ORDER BY AVG(dnf.[Number of dnf])) as [Danger level],
ROUND(CUME_DIST() OVER (ORDER BY AVG(dnf.[Number of dnf])),2) as [Cume dist]
FROM (
	SELECT rs.raceId, count(*) as [Number of dnf]
	FROM results rs JOIN status s ON (rs.statusId = s.statusId)
	WHERE LOWER(s.status) <> 'Finished'
	GROUP BY rs.raceId
	) as dnf
JOIN races r ON (r.raceId = dnf.raceId)
JOIN circuits c ON (r.circuitId = c.circuitId)
GROUP BY c.circuitId,c.name






/*Prikazati SQL upit koji koristi naprednije tehnike grupisanja podataka kao što su sumiranje
podataka po više dimenzija, grupisanje po hijerarhijama (2p).*/

/* ukupan broj osvojenih bodova po vozaču na nivou karijere, 
po sezoni i po sezoni na određenoj stazi [vozač], [vozač, godina] i [vozač, godina, staza]*/

SELECT d.driverRef,SUM(rs.points) as [Total points],
CASE WHEN GROUPING(r.year) = 1 THEN NULL ELSE r.year END AS Season,
CASE WHEN GROUPING(c.name) = 1 THEN NULL ELSE c.name END AS Circuit
FROM drivers d JOIN results rs ON (d.driverId = rs.driverId)
JOIN races r ON (r.raceId = rs.raceId)
JOIN circuits c ON (r.circuitId = c.circuitId)
GROUP BY ROLLUP(d.driverRef,r.year,c.name)
ORDER BY d.driverRef, r.year;



/*Prikazati primenu agregacionih funkcija u kombinaciji sa WINDOW klauzulom za izračunavanje
različitih vrednosti (npr. pokretni prosek, kumulativni zbir, procentualni udeo)*/


/*Kumulativno vreme svih pit stopova po vozaču u trci + prosecno vreme pit_stops po trci i minimalno vreme na trci + */


SELECT r.name as [race name],d.forename, d.surname, ps.lap, ps.duration as [pit time sec],
SUM(ps.duration) OVER (PARTITION BY r.raceId, ps.driverId ORDER BY ps.lap) as [cumulative total pit time sec],
CAST(ROUND(AVG(ps.duration) OVER (PARTITION BY r.raceId),3) as decimal (6,3)) as [AVG time in pit_stops],
MIN(ps.duration) OVER (PARTITION BY r.raceId) as [MIN pit time on the race],
CAST(ROUND(ps.milliseconds * 100.0 / rs.milliseconds,2) as decimal (5,2)) as [pit_time vs race_time in %],
COUNT(*) OVER (PARTITION BY r.raceId,ps.driverId ORDER BY ps.lap) as [pit number],
RANK() OVER (PARTITION BY r.raceId ORDER BY ps.duration) as [pit rank]
FROM pit_stops ps JOIN drivers d ON (ps.driverId = d.driverId)
JOIN races r ON (ps.raceId = r.raceId)
JOIN results rs ON (r.raceId = rs.raceId AND d.driverId = rs.driverId)
ORDER BY r.raceId,d.driverId, ps.lap;




/*Prikazati primenu agregacionih funkcija sa WINDOW klauzulom uz ograničavanje dela particije
(prikaz izračunavanja u okviru definisanog segmenta podataka) (3p)*/



--Prosečni bodovi prethodne 3 trke po vozaču za predviđanje forme



SELECT r.name as [race name],r.year,r.round, rs.points, d.forename, d.surname,
ROUND(AVG(rs.points) OVER (PARTITION BY d.driverId ORDER BY r.year DESC,r.round ROWS BETWEEN 2 PRECEDING AND CURRENT ROW),2) as [avg points(previous 3 race)],
MAX(rs.points) OVER (PARTITION BY d.driverId ORDER BY r.year DESC, r.round ROWS BETWEEN CURRENT ROW AND 1 FOLLOWING) as [max points (current and following race)],
CASE WHEN AVG(rs.points) OVER (PARTITION BY d.driverId ORDER BY r.year DESC, r.round ROWS BETWEEN 2 PRECEDING AND CURRENT ROW) >= 20.0 THEN 'TOP FORM' 
ELSE 'BAD FORM' END AS [form status]
FROM results rs JOIN drivers d ON (rs.driverId = d.driverId)
JOIN races r ON (rs.raceId = r.raceId)
ORDER BY r.year DESC,d.driverId,r.round;




/*Prikazati SQL upit sa transformacijom podataka primenom PIVOT funkcije. Prikazati rezultat pre i
posle transformacije (3p).*/


--pre promene
SELECT d.nationality,CONCAT(CAST((r.year/10)*10 AS VARCHAR),'s') as [decade], COUNT(*)
FROM results rs JOIN drivers d ON (rs.driverId = d.driverId)
JOIN races r ON (rs.raceId = r.raceId)
WHERE rs.position = 1
GROUP BY d.nationality, (r.year/10)*10;



--posle promene
SELECT * 
FROM (

	SELECT d.nationality,CONCAT(CAST((r.year/10)*10 AS VARCHAR),'s') as [decade], COUNT(*) as [Number of wins]
	FROM results rs JOIN drivers d ON (rs.driverId = d.driverId)
	JOIN races r ON (rs.raceId = r.raceId)
	WHERE rs.position = 1
	GROUP BY d.nationality, (r.year/10)*10
) as src
PIVOT(

	SUM([Number of wins]) FOR [decade] IN (
	[1950s], [1960s],[1970s],[1980s],[1990s],
	[2000s], [2010s])


)as pvt;



/*Kreirati najmanje jedan pogled (SQL View) na osnovu nekog kompleksnijeg upita korišćenog u
analizi (2p). Materijalizovati kreirani pogled putem CREATE TABLE AS SELECT.*/

--pogled 1
GO
CREATE VIEW vw_NationalityWinsByDecade AS
SELECT * 
FROM (

	SELECT d.nationality,CONCAT(CAST((r.year/10)*10 AS VARCHAR),'s') as [decade], COUNT(*) as [Number of wins]
	FROM results rs JOIN drivers d ON (rs.driverId = d.driverId)
	JOIN races r ON (rs.raceId = r.raceId)
	WHERE rs.position = 1
	GROUP BY d.nationality, (r.year/10)*10
) as src
PIVOT(

	SUM([Number of wins]) FOR [decade] IN (
	[1950s], [1960s],[1970s],[1980s],[1990s],
	[2000s], [2010s])


)as pvt;
GO	

SELECT * FROM vw_NationalityWinsByDecade;
SELECT nationality, [1950s]
FROM vw_NationalityWinsByDecade;


SELECT * INTO mv_NationalityWinsByDecade FROM vw_NationalityWinsByDecade;
/*CREATE TABLE mv_NationalityWinsByDecade AS
SELECT * FROM vw_NationalityWinsByDecade;*/




--pogled 2

GO
CREATE VIEW vw_DriverPointsHierachy AS
SELECT d.driverRef,SUM(rs.points) as [Total points],
CASE WHEN GROUPING(r.year) = 1 THEN NULL ELSE r.year END AS Season,
CASE WHEN GROUPING(c.name) = 1 THEN NULL ELSE c.name END AS Circuit
FROM drivers d JOIN results rs ON (d.driverId = rs.driverId)
JOIN races r ON (r.raceId = rs.raceId)
JOIN circuits c ON (r.circuitId = c.circuitId)
GROUP BY ROLLUP(d.driverRef,r.year,c.name)
GO


--pogled 3

GO
CREATE VIEW vw_goodDrivers_2008 AS
SELECT d.driverRef, d.number, d.forename, d.surname, d.nationality, 
       c.name as [constructor], r.name as [race], rs.position as [position race]
FROM drivers d JOIN results rs ON d.driverId = rs.driverId 
JOIN constructors c ON rs.constructorId = c.constructorId
JOIN races r ON rs.raceId = r.raceId
WHERE rs.position <= 3 AND r.year = 2008
  AND rs.constructorId NOT IN 
(SELECT cs.constructorId
 FROM constructor_standings cs 
 JOIN constructors c2 ON cs.constructorId = c2.constructorId  
 JOIN races r2 ON cs.raceId = r2.raceId                      
 WHERE r2.year = 2008                                        
   AND r2.round = (
   SELECT MAX(round) FROM races WHERE year = 2008)
   AND cs.position <= 5
);
GO


GO
CREATE VIEW vw_championshipTitles AS 
SELECT driverId, COUNT(position) as Titles
FROM driver_standings 
WHERE position = 1 AND raceId IN (SELECT r.raceId
FROM races r
WHERE r.round = (SELECT MAX(r2.round) FROM races r2 WHERE r2.year = r.year))
GROUP BY driverId
GO

select * from vw_championshipTitles;

SELECT * FROM circuits;
SELECT * FROM results;
SELECT * FROM constructors;
SELECT * FROM constructor_results;
SELECT * FROM constructor_standings;

SELECT races.circuitId, races.year from results
JOIN races ON (results.raceId = races.raceId)
WHERE circuitId = 54;


DROP VIEW vw_standingsPerSeason
SELECT * FROM vw_standingsPerSeason
ORDER BY year DESC, position ASC;

CREATE VIEW vw_standingsPerSeason AS
SELECT c.name,r.year,cs.position,cs.points
FROM constructor_standings cs
JOIN races r 
    ON r.raceId = cs.raceId JOIN constructors c ON (cs.constructorId = c.constructorId)
JOIN (
    SELECT
        r2.year,
        MAX(r2.round) AS max_round
    FROM races r2
    GROUP BY r2.year
) last_r
    ON last_r.year = r.year
   AND last_r.max_round = r.round
   ORDER BY year DESC, position


   SELECT
    r.[year],
    c.[name]       AS constructor_name,
    cs.[position],
    cs.[points]
FROM constructor_standings cs
JOIN races r
    ON r.raceId = cs.raceId
JOIN constructors c
    ON c.constructorId = cs.constructorId
WHERE r.[year] = 2017
  AND r.[round] = (
      SELECT MAX(r2.[round])
      FROM races r2
      WHERE r2.[year] = r.[year]
  )
ORDER BY cs.[position];

select * from status

SELECT * from races WHERE name = 'Austrian Grand Prix' AND year = 2014
ORDER BY raceId;



GO
CREATE VIEW vw_racesAnlayze AS 
SELECT rs.resultId, rs.raceId, r.name as [race name],   rs.driverId, d.forename, d.surname, d.nationality, c.name as constructor, c.constructorId, rs.number, rs.grid, rs.positionOrder, rs.points,
rs.laps, rs.time, rs.milliseconds, rs.fastestLap, rs.fastestLapSpeed, rs.fastestLapTime, rs.statusId, s.status, r.year
FROM results rs JOIN drivers d ON (rs.driverId = d.driverId) JOIN constructors c ON (rs.constructorId = c.constructorId) 
JOIN status s ON (rs.statusId = s.statusId) JOIN races r ON (r.raceId = rs.raceId)
GO


CREATE VIEW vw_ConstructorStandings AS
SELECT 
    c.name,
    r.year, 
    cs.position, 
    cs.points,
    SUM(cs.wins) AS TotalWins,
    SUM(CASE WHEN cs.position <= 3  THEN 1 ELSE 0 END) AS TotalPodiums
FROM constructor_standings cs
JOIN races r ON r.raceId = cs.raceId 
JOIN constructors c ON cs.constructorId = c.constructorId
JOIN (
    SELECT r2.year, MAX(r2.round) AS max_round
    FROM races r2
    GROUP BY r2.year
) last_r ON last_r.year = r.year AND last_r.max_round = r.round
--WHERE r.year = @year
GROUP BY c.name, r.year, cs.position, cs.points  
ORDER BY r.year DESC, cs.position;