--Query question no.1	
SELECT "BillingCountry", count(*) as "Count" 
FROM public."Invoice"
GROUP BY "BillingCountry"
ORDER BY "Count" DESC, "BillingCountry" ASC
LIMIT 10;

--Query question no.2
SELECT 
	g."Name" as genre_name,
	SUM(il."Quantity" * il."UnitPrice") as total_sales
from "InvoiceLine" as il
-- join invoiceline dengan track
inner join "Track" as t on il."TrackId" = t."TrackId"
--join track dengan genre
inner join "Genre" as g on t."GenreId" = g."GenreId"
group by g."Name"
order by total_sales DESC
limit 10;

SELECT 
	"Genre"."Name" as genre_name, 
	SUM("InvoiceLine"."Quantity" * "InvoiceLine"."UnitPrice") as total_sales
from "InvoiceLine" 
-- join invoiceline dengan track 
inner join "Track" on "InvoiceLine"."TrackId" = "Track"."TrackId" 
--join track dengan genre 
inner join "Genre" on "Track"."GenreId" = "Genre"."GenreId" 
group by "Genre"."Name" 
order by total_sales DESC
limit 10;

--Query qestion no.3
SELECT 
	"Customer"."FirstName" as customer_first_name,
	"Customer"."LastName" as customer_last_name,
	CONCAT("FirstName",' ', "LastName") as full_name,
	"Customer"."Email" as customer_email,
	SUM("Total") as total_spending
from "Customer"
inner join "Invoice" on "Invoice"."CustomerId" = "Customer"."CustomerId"
group by "Customer"."FirstName", "Customer"."LastName", "Customer"."Email"
order by total_spending DESC
limit 10;

--Query question no.4
--step 1 find to_country with most invoices
--kita simpan top_country sebagai CTE

with top_country as(
	select "BillingCountry", count("InvoiceId") from "Invoice" 
	group by "BillingCountry"
	order by count("InvoiceId") DESC, "BillingCountry" ASC
	limit 10
)

-- Step 2: Find the top city in that country
select 
	"BillingCountry" as country_name,
	"BillingCity" as city_name, count("InvoiceId") 
from "Invoice"
where "BillingCountry" in (select "BillingCountry" from top_country)
group by "BillingCountry", "BillingCity"
order by count("InvoiceId") DESC
limit 10;

--Query question no.5
--Assist the product team in selecting the songs to be included in the store.
--(Hint: Find the genres that are popular in the United Kingdom. 
--Popularity is determined by the number of purchases of tracks (quantity) in that genre.)
-- So we have to determine the genre which mostly popular in the UK

select g."Name" as genre_name,
	SUM(il."Quantity") as quantity_UK
from "Genre" g
join "Track" t on t."GenreId" = g."GenreId"
join "InvoiceLine" il on il."TrackId" = t."TrackId"
join "Invoice" i on i."InvoiceId" = il."InvoiceId"
--don't forget we only need UK
where i."BillingCountry" = 'United Kingdom'
group by g."Name"
order by SUM(il."Quantity") DESC
limit 10;



--Query question no.6
--The Product Team wants to market albums that are popular in the USA to be marketed in other countries.
--Help the product team by searching for the 10 most popular albums in the USA based on album units sold
-- get albums which popular in USA

select 
	a."AlbumId" as album,
	a."Title" as album_title,
	i."BillingCountry",
	sum("Quantity") as total_album_sold
from "Album" as a
join "Track" as t on t."AlbumId" = a."AlbumId"
join "InvoiceLine" as il on il."TrackId" = t."TrackId"
join "Invoice" as i on i."InvoiceId" = il."InvoiceId"
--only USA
where i."BillingCountry" = 'USA'
group by i."BillingCountry", a."AlbumId"
order by total_album_sold DESC
limit 10;


--Query question no.7
--Step 1 searching for number of unique customers
WITH UniqueCustomers AS (
	select  
		"BillingCountry",
		count(distinct "CustomerId") as total_number_customer
    from "Invoice"
    group by "BillingCountry"
),
--Step 2 Concatenate Invoice and InvoiceLine and multiply Q*UP
TotalSales as (
	select 
		i."InvoiceId",
		i."CustomerId",
		i."BillingCountry",
		(il."Quantity" * il."UnitPrice") as total_sales
	from "Invoice" i
	join "InvoiceLine" il
		on il."InvoiceId" = i."InvoiceId" 	
)
--Step 3 main query (in the main query we dont use "," in the end of CTE)
select
	case when uc."total_number_customer" = 1 then 'Other'
		else ts."BillingCountry" 
	end as "Country Group",
	count(distinct ts."CustomerId") as total_number_customer,
	sum(ts.total_sales) as total_number_invoices,
	(SUM(ts.total_sales) / COUNT(DISTINCT ts."CustomerId")) AS "Average Sales Value per Customer",
	(sum(ts.total_sales) / count(ts."InvoiceId")) AS "avg_order_value"
from TotalSales ts
join UniqueCustomers uc 
	on uc."BillingCountry" = ts."BillingCountry"
group by "Country Group"
order by  total_number_invoices DESC;


	
--Query question no 8

select 
	g."Name" as genre_name,
	i."BillingCountry" as country,
	sum(il."UnitPrice" * il."Quantity") as total
from "Genre" g
join "Track" t on g."GenreId" = t."GenreId" 
join "InvoiceLine" il on il."TrackId" = t."TrackId"
join "Invoice" i on i."InvoiceId" = il."InvoiceId"
where "BillingCountry" = 'USA'
group by genre_name, country
order by total asc;


--Query question no 9
-- We want to advertise songs to the customer based on how much
-- each customers spent per genre. 
--Help Marketing Team to find Top genre for each customers with
-- the most spent
--we use 2 CTE

with total_customers as (
select 
	c."CustomerId", 
	c."FirstName", 
	c."LastName", 
	g."Name" as genre_name,
	sum(il."UnitPrice" * il."Quantity") as total
from "Customer" c
inner join "Invoice" i
	on c."CustomerId" = i."CustomerId"
inner join "InvoiceLine" il
	on il."InvoiceId" = i."InvoiceId"
inner join "Track" t
	on t."TrackId" = il."TrackId" 
inner join "Genre" g
	on g."GenreId" = t."GenreId"
group by 1,2,3,4
order by 5 desc 
),
per_customer_rank as (
select 
	tc.*,
	dense_rank() over(partition by tc."CustomerId" order by total desc) as genre_rank
from total_customers tc
)
select 
	"CustomerId", 
	"FirstName", 
	"LastName", 
	genre_name,
	genre_rank,
	total
from per_customer_rank
where genre_rank = 1 
order by "CustomerId", total DESC;


--Query question no 10 
--top 10 countries with the highest-spending customers.
select 
	"BillingCountry",
	sum("Total") as total_sales_per_country
from "Invoice" i
group by 1
order by 2 desc;
	
	select * from "Invoice";

