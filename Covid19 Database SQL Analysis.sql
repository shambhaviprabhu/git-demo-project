

Use [covid19db];
GO
Select * from [dbo].[CovidDeaths];
GO
Select * from [dbo].[CovidVaccinations];



Select [location],[date],[total_cases] ,[new_cases],[total_deaths],[population]
from [dbo].[CovidDeaths]
order by [location],[date];

-- Looking at total cases Vs Total Deaths
-- Shows likelihood of dyeing if one gets Covid in their country

Select [location],[date],[total_cases],[total_deaths],
cast(round([total_deaths]/NULLIF(CAST([total_cases] AS DECIMAL(18,2)), 0)*100,2) as Decimal(18,2)) AS Death_Percentage
from [dbo].[CovidDeaths]
order by Death_Percentage desc ;


-- Looking at Total_Deaths Vs the Total_population.
-- Shows what percentage of population were affected by Covid

Select [location],[date],[total_cases],[total_deaths],[population],
cast([total_cases] As Decimal(18,6))/cast([population] As Decimal(18,6))*100 as Covid_Cases_Percentage
from
[dbo].[CovidDeaths]
order by [location],[date];

-- Looking at top 10 Locations with highest infection rate

Select top 10 [location],
Max(cast([total_cases]as bigint)) as Total_cases
from [dbo].[CovidDeaths]
where [continent] is not Null
group by [location]
order by total_cases desc;


-- Looking for countries with highest infection rate compared to population.

Select [location],[population],Max(cast([total_cases] as bigint))as Max_infected_count,
Max(cast([total_cases] as bigint))/cast([population]as decimal(18,6))*100 As Population_infected_Percentage 
from [dbo].[CovidDeaths]
where continent is not null
group by [location],[population]
order by Population_infected_Percentage desc ;

-- Looking for countries with highest death Count per Population.

Select top 10 [location],[population],Max([total_deaths]) as Total_Death_count,
Max([total_deaths])/(cast([population] as decimal(18,6)))*100 as Death_Percentage
From [dbo].[CovidDeaths]
where continent is not null
Group by [location],[population]
order by Death_Percentage desc;
-- Looking for countries with highest no of Deaths

Select [location],
Max(cast([total_deaths]as bigint)) as Total_Death_Count
from [dbo].[CovidDeaths]
where [continent] is not Null
group by [location]
order by Total_Death_count desc;

-- Breaking things down by Continent

Select [location] as Continents,
Max(cast([total_deaths]as bigint)) as Total_Death_Count
from [dbo].[CovidDeaths]
where [continent] is  Null
group by [location]
order by Total_Death_count desc;

-- Global Numbers
Select sum([new_cases])as Total_cases_reported ,
sum([new_deaths]) as Total_deaths_reported,
sum([new_deaths])/sum(cast([new_cases] as decimal(18,6)))* 100 as Death_Percentage
from [dbo].[CovidDeaths]
where [continent] is not null
;

-- Looking at total Population Vs Vaccinations

With CTE_PopVsVac AS(
Select dea.Continent,
dea.Location ,
dea.Date,
dea.population,
vac.new_vaccinations,
sum(vac.[new_vaccinations])over(partition by dea.location order by dea.date)as RollingPeople_Vaccinated
from [dbo].[CovidVaccinations] vac
Join [dbo].[CovidDeaths] Dea
on dea.location = vac.location
and dea.date = vac.date
where dea.continent is not null
)

Select continent,
Location ,
date,
population,
new_vaccinations,
RollingPeople_Vaccinated,
RollingPeople_Vaccinated/population*100 as Percentage_Vaccinated
from CTE_PopVsVac
order by Continent , Location;


-- With Temp Table

Drop Table if exists #PercentPopulationVaccinated
Create table #PercentPopulationVaccinated
(
continent nvarchar (255),
Location nvarchar (255),
date datetime,
population numeric,
new_vaccinations numeric,
RollingPeople_Vaccinated numeric)

Insert into #PercentPopulationVaccinated
Select dea.Continent,
dea.Location ,
dea.Date,
dea.population,
vac.new_vaccinations,
sum(vac.[new_vaccinations])over(partition by dea.location order by dea.date)as RollingPeople_Vaccinated
from [dbo].[CovidVaccinations] vac
Join [dbo].[CovidDeaths] Dea
on dea.location = vac.location
and dea.date = vac.date
where dea.continent is not null;

Select * from #PercentPopulationVaccinated
where location = 'India';

-- Create Views
DROP VIEW IF EXISTS dbo.NewCases_Vs_Vaccines;
GO

Create View NewCases_Vs_Vaccines As
Select dea.Continent,
dea.Location ,
dea.Date,
dea.population,
dea.new_cases,
dea.new_deaths,
vac.new_vaccinations,
sum(vac.[new_vaccinations])over(partition by dea.location order by dea.date)as RollingPeople_Vaccinated
from [dbo].[CovidDeaths] dea
join [dbo].[CovidVaccinations] vac
on dea.location = vac.location
AND dea.date = vac.date
where  dea.continent is not null;


Select * from NewCases_Vs_Vaccines
where location = 'India';

-------------
-- Total cases,deaths and deaths_percentage by country                  
Select location,
Max([total_cases]) as Total_cases,
Max([total_deaths])as Total_deaths,
Max([total_deaths])/Max(cast([total_cases] as decimal(18,6)))*100 as Death_Percentage
from [dbo].[CovidDeaths]
where continent is not null
Group by location
order by location;

-- Countries with highest death count

Select top 10 location, Max([total_deaths]) as Total_deaths
from [dbo].[CovidDeaths]
where continent is not null
group by location
order by Total_deaths desc;

-- Daily new cases for a country plus the Covid_Growth_rate
With Cte_Daily_cases AS(
SELECT 
Location,
[date],
total_cases,
LAG(total_cases) OVER (PARTITION BY Location ORDER BY date) AS Previous_total_cases,
total_cases - LAG(total_cases) OVER (PARTITION BY Location ORDER BY date) AS Daily_new_cases
FROM [dbo].[CovidDeaths]
WHERE continent IS NOT NULL
)

Select Location,
[date],
total_cases,
Daily_new_cases,
Daily_new_cases - LAG(Daily_new_cases) OVER (PARTITION BY location ORDER BY date) AS growth_rate
from Cte_Daily_cases
ORDER BY Location, Date;

-- Rolling 7-day average of new cases 

Select Location , Date ,
avg([new_cases])over
(partition by location order by date ROWS BETWEEN 6 PRECEDING AND CURRENT ROW)as Rolling_7_Days_Avg_Cases
from [dbo].[CovidDeaths]
where continent is not null;

-- Peak infection day per country

With Cte_Ranking As(
Select Location , date,[new_cases],
row_number()over(partition by location order by isnull(new_cases,0) desc) as ranking 
from [dbo].[CovidDeaths]
where continent is not null)

Select Location , Date ,New_cases as Max_Cases_Reported_on_Single_Day
from Cte_ranking
where ranking = 1
order by Max_Cases_Reported_on_Single_Day desc;

--  Vaccination percentage by country

SELECT dea.location,
dea.population,
MAX(vac.total_vaccinations) AS total_vaccinations,
MAX(vac.total_vaccinations) /convert(decimal(18,2),dea.population)*100 AS vaccination_percentage
FROM CovidDeaths dea
JOIN CovidVaccinations vac
ON dea.location = vac.location
AND dea.date = vac.date
where dea.continent is not null
GROUP BY dea.location, dea.population
order by vaccination_percentage  ;

-- Countries where vaccinations surpassed infections

SELECT dea.location ,Max(vac.[total_vaccinations])as Total_vaccinations,
Max(dea.[total_cases]) as Total_covid_cases
FROM CovidDeaths dea
JOIN CovidVaccinations vac
ON dea.location = vac.location
AND dea.date = vac.date
where dea.continent is not null
GROUP BY dea.location
HAVING MAX(vac.total_vaccinations) > MAX(dea.total_cases);

-- Top 5 countries by vaccination rate

SELECT TOP 5
dea.location,
convert(Decimal(18,2),(round((MAX(vac.total_vaccinations)/ dea.population *100),2))) AS vaccination_rate
FROM CovidDeaths dea
JOIN CovidVaccinations vac
ON dea.location = vac.location
AND dea.date = vac.date
GROUP BY dea.location, dea.population
ORDER BY vaccination_rate DESC;
 
 