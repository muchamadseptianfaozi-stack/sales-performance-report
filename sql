---------SALES PERFORMA REPORT---27-01-2026
--- KPI
	--Berapa total penjualan?
	--Berapa total order?
	--Berapa total produk terjual?
	--Berapa rata-rata nilai transaksi?
---SALES TREND (WAKTU) 							--(INI BSNS QUESTION)
	--Bagaimana tren penjualan tiap bulan?		--(INI KOLOM DIDALMNYA)
---SALES BY PRODUCT CATEGORY
	--Kategori produk mana yang paling laku?
---TOP PRODUCT SUB CATEGORY
	--Sub kategori apa yang paling banyak menyumbang sales?
---DISCOUNT ANALYSIS(+ kolom total sales)
	--Berapa total diskon yang diberikan?
	--Produk kategori mana yang paling sering didiskon?
---ORDER STATUS ANALYSIS
	--Berapa persen order berhasil?
	--Berapa yang dibatalkan?
---TOP CUSTOMER ANALYSIS
	--Siapa customer dengan pembelian tertinggi?
	--Siapa yang paling sering order?


	
	
	----new episode cleaning
	
	create table raw_sales (
		raw_text text
	);
	
	--import
	copy raw_sales 
	from 'D:\Karir Latihan Kerja\SQL\dataset\sales performance report\raw_data.csv'
	delimiter ','
	csv;
	
	select * from raw_sales limit 50;
	
	--hapus garis pemisah (----+-----+)
	delete from raw_sales 
	where raw_text like '+%';
	
	-- hapus header
	delete from raw_sales 
	where raw_text ilike '%order_id%';
	
	-- bersihkan karakter delimiter awal n akhir (|)
	update raw_sales 
	set raw_text = TRIM(both '|' from raw_text);
	
	-- pecah menjadi beberapa kolom (split)
	
	create table staging_sales as 
	select 
		trim(split_part(raw_text, '|',1)) as order_id,
		trim(split_part(raw_text, '|',2)) as order_status,
		trim(split_part(raw_text, '|',3)) as customer_name,
		trim(split_part(raw_text, '|',4)) as order_date,
		trim(split_part(raw_text, '|',5)) as quantity,
		trim(split_part(raw_text, '|',6)) as sales,
		trim(split_part(raw_text, '|',7)) as discount,
		trim(split_part(raw_text, '|',8)) as profit,
		trim(split_part(raw_text, '|',9)) as category,
		trim(split_part(raw_text, '|',10)) as sub_category
	from raw_sales;
	
	select * from staging_sales limit 50;
	
	-- cek data bermaslah
	select * 
	from staging_sales
	where order_id !~ '^[0-9]+$';
	
	-- buat final tabel
	create table sales_clean as 
	select 
		order_id::int,
		order_status,
		customer_name,
		order_date::date,
		quantity::int,
		sales::numeric,
		discount::numeric,
		profit::numeric,
		category,
		sub_category
	from staging_sales
	where order_id ~ '^[0-9]+$';
	
	select * from sales_clean limit 100;
	select * from sales_clean where order_status is null;
	
	--CLEANING PART 2
	
	select count(*) from sales_clean where order_id is null;
	select * from sales_clean where order_date is null;
	-- cek duplikasi
	select 
		order_id,
		count(*)
	from sales_clean 
	group by order_id 
	having count(*) > 1;
	
	select * from sales_clean where order_id = 29795 or order_id = 31781 or order_id = 40519 ;
	
	-- hapus duplikasi
	
	DELETE FROM sales_clean
	WHERE order_status = 'Order Cancelled'
	AND order_id IN (
			    SELECT order_id
			    FROM sales_clean
			    WHERE order_status = 'Order Finished'
			);
	
	select 
		order_status,
		count(*)
	from sales_clean 
	group by order_status;
	
	--column name & data type
	select column_name, data_type from information_schema.columns where table_name = 'sales_clean' ;
	
	--- KPI
	--Berapa total penjualan?
	
		create view sc_total_penjualan as ;
		
		select 
			SUM(sales) as Total_Penjualan
		from sales_clean
		where order_status = 'Order Finished';
		
	--Berapa total order?
	
		create view sc_total_order as; select 
			count(distinct order_id) as Total_order
		from sales_clean
		where order_status = 'Order Finished';
		
	--Berapa total produk terjual?
	
		create view sc_produk_terjual as; select 
			SUM(quantity) as Total_produk_terjual 
		from sales_clean 
		where order_status = 'Order Finished';
	
	--Berapa rata-rata nilai transaksi?
		
		create view sc_avg_nilaitransaksi as; select 
			round(SUM(sales)/count(distinct order_id),2) as avg_transaksi 
		from sales_clean 
		where order_status = 'Order Finished';
	
	-- Total Profit 
		
		create view sc_total_profit as; select 
			SUM(profit) as total_profit 
		from sales_clean 
		where order_status = 'Order Finished';
	
	-- profit margin 
		
		create view sc_1profit_margin as; SELECT 
	    	ROUND(SUM(profit) / SUM(sales) * 1.0, 2) AS profit_margin_pct
		FROM sales_clean
		WHERE order_status = 'Order Finished';
		
		SELECT 
	    	SUM(profit) / SUM(sales) * 100 AS profit_margin_pct
		FROM sales_clean
		WHERE order_status = 'Order Finished';
		
		
---SALES TREND (WAKTU) 							--(INI BSNS QUESTION)
	--Bagaimana tren penjualan tiap bulan?		--(INI KOLOM DIDALMNYA)
	
		create view sc_tren_waktu as select 
			date_trunc('month', order_date) as date_month,
			SUM(sales) as total_sales
		from sales_clean 
		group by date_trunc('month', order_date) 
		order by 1;
		
		
---SALES BY PRODUCT CATEGORY
	--Kategori produk mana yang paling laku?
	
	create view sc_produk_kategori_laku as; select 
		category,
		SUM(quantity) as total_sales
	from sales_clean 
	group by 1
	order by 2 desc;
	
	select distinct sub_category from sales_clean;
	
---TOP PRODUCT SUB CATEGORY
	--Sub kategori apa yang paling banyak menyumbang sales?
	
	create view sc_subkategori_sales as select 
		sub_category,
		SUM(sales) as total_sales
	from sales_clean
	group by sub_category 
	order by 2 desc;
	
---DISCOUNT ANALYSIS(+ kolom total sales)
	--Berapa total diskon yang diberikan?
	--Produk kategori mana yang paling sering didiskon?
	
	create view sc_total_diskon as; select 
		SUM(sales * discount) as total_discount 
	from sales_clean ;
	
	create view sc_produk_diskon as; select 
		category,
		count(*) as jumlah_diskon 
	from sales_clean 
	where discount > 0 
	group by 1
	order by 2 desc;
---ORDER STATUS ANALYSIS
	--Berapa persen order berhasil?
	--Berapa yang dibatalkan?
	
	create view sc_2persen_orderberhasil as select 
		order_status,
		count(*) as total_order ,
		round( 
				count(*) * 1.0 / sum(count(*)) over (),
				2
			) as presentase 
	from sales_clean 
	group by order_status ; 	
	
---TOP CUSTOMER ANALYSIS
	--Siapa customer dengan pembelian tertinggi?
	--Siapa yang paling sering order?
	
	create view sc_cus_pembeliantertinggi as select 
		customer_name,
		SUM(sales) as total_sales 
	from sales_clean 
	group by 1
	order by 2 desc
	limit 5;
	
	create view sc_cus_seringorder as select 
		customer_name,
		count(order_id) as total_order
	from sales_clean 
	group by 1
	order by 2 desc
	limit 5;
