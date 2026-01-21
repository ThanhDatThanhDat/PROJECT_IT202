create database logistics_db;
use logistics_db;

create table shippers (
    shipper_id int primary key,
    full_name varchar(100) not null,
    phone varchar(20) unique,
    license_type varchar(10) not null,
    rating decimal(2,1) default 5.0,
    check (rating between 0 and 5)
);
create table vehicle_details (
    vehicle_id int primary key,
    shipper_id int,
    license_plate varchar(20) unique,
    vehicle_type varchar(20),
    max_payload int,
    check (max_payload > 0),
    foreign key (shipper_id) references shippers(shipper_id)
);

create table shipments (
    shipment_id int primary key,
    goods_name varchar(200),
    actual_weight decimal(10,2),
    goods_value decimal(15,2),
    status varchar(50),
    check (actual_weight > 0)
);

create table delivery_orders (
    order_id int primary key,
    shipment_id int,
    shipper_id int,
    assigned_time datetime default current_timestamp,
    delivery_fee decimal(15,2),
    status varchar(50),
    foreign key (shipment_id) references shipments(shipment_id),
    foreign key (shipper_id) references shippers(shipper_id)
);

create table delivery_log (
    log_id int primary key,
    order_id int,
    current_location varchar(200),
    log_time datetime,
    note varchar(200),
    foreign key (order_id) references delivery_orders(order_id)
);

insert into shippers (shipper_id, full_name, phone, license_type, rating) values
(1,'Nguyen Van An','0901234567','C',4.8),
(2,'Tran Thi Binh','0912345678','A2',5.0),
(3,'Le Hoang Nam','0983456789','FC',4.2),
(4,'Pham Minh Duc','0354567890','B2',4.9),
(5,'Hoang Quoc Viet','0775678901','C',4.7);

insert into vehicle_details (vehicle_id, shipper_id, license_plate, vehicle_type, max_payload) values
(101,1,'29C-123.45','Tải',3500),
(102,2,'59A-888.88','Xe máy',500),
(103,3,'15R-999.99','Container',32000),
(104,4,'30F-111.22','Tải',1500),
(105,5,'43C-444.55','Tải',5000);

insert into shipments (shipment_id, goods_name, actual_weight, goods_value, status) values
(5001,'Smart TV Samsung 55 inch',25.5,15000000,'In Transit'),
(5002,'Laptop Dell XPS',2.0,35000000,'Delivered'),
(5003,'May nen khi cong nghiep',450.0,120000000,'In Transit'),
(5004,'Thung trai cay nhap khau',15.0,2500000,'Returned'),
(5005,'May giat LG Inverter',70.0,9500000,'In Transit');

insert into delivery_orders (order_id, shipment_id, shipper_id, assigned_time, delivery_fee, status) values
(9001,5001,1,'2024-05-20 08:00:00',2000000,'Processing'),
(9002,5002,2,'2024-05-20 09:30:00',3500000,'Finished'),
(9003,5003,3,'2024-05-20 10:15:00',2500000,'Processing'),
(9004,5004,5,'2024-05-21 07:00:00',1500000,'Finished'),
(9005,5005,4,'2024-05-21 08:45:00',2500000,'Pending');

insert into delivery_log (log_id, order_id, current_location, log_time, note) values
(1,9001,'Kho tong Ha Noi','2021-05-15 08:15:00','Roi kho'),
(2,9001,'Tram thu phi Phu Ly','2021-05-17 10:00:00','Dang giao'),
(3,9002,'Quan 1 TP HCM','2024-05-19 10:30:00','Da den diem dich'),
(4,9003,'Cang Hai Phong','2024-05-20 11:00:00','Roi kho'),
(5,9004,'Kho hoan hang Da Nang','2024-05-21 14:00:00','Da nhap kho');

set sql_safe_updates = 0;

update delivery_orders d
join shipments s
    on d.shipment_id = s.shipment_id
set d.delivery_fee = d.delivery_fee * 1.1
where d.status = 'Finished'
  and s.actual_weight > 100;

set sql_safe_updates = 1;


set sql_safe_updates = 0;
delete from delivery_log
where log_time < '2024-05-17';
set sql_safe_updates = 1;

 -- Phần 2
-- Câu 1
select license_plate, vehicle_type, max_payload
from vehicle_details
where max_payload > 5000
   or (vehicle_type = 'Container' and max_payload < 2000);

-- Câu 2
select full_name, phone
from shippers
where rating between 4.5 and 5.0
  and phone like '090%';

-- Câu 3
select shipment_id, goods_name, goods_value
from shipments
order by goods_value desc
limit 2 offset 2;

-- PHẦN 3: TRUY VẤN NÂNG CAO (20 ĐIỂM)
select s.full_name,
       sh.shipment_id,
       sh.goods_name,
       d.delivery_fee,
       d.assigned_time
from delivery_orders d
join shippers s on d.shipper_id = s.shipper_id
join shipments sh on d.shipment_id = sh.shipment_id;

-- Câu 2
select s.full_name,
       sum(d.delivery_fee) as total_fee
from shippers s
join delivery_orders d on s.shipper_id = d.shipper_id
group by s.full_name
having sum(d.delivery_fee) > 3000000;

-- Câu 3
select shipper_id, full_name, rating
from shippers
where rating = (select max(rating) from shippers);

-- PHẦN 4: INDEX & VIEW (10 ĐIỂM)
create index idx_shipment_status_value
on shipments (status, goods_value);

-- View
create view vw_driver_performance as
select s.full_name,
       count(d.order_id) as total_orders,
       sum(d.delivery_fee) as total_revenue
from shippers s
join delivery_orders d on s.shipper_id = d.shipper_id
where d.status <> 'Cancelled'
group by s.full_name;

PHẦN 5: TRIGGER (10 ĐIỂM)
delimiter $$

-- Trigger 1
create trigger trg_after_delivery_finish
after update on delivery_orders
for each row
begin
    if new.status = 'Finished'
       and old.status <> 'Finished' then
        insert into delivery_log (order_id, current_location, log_time, note)
        values (new.order_id,'Tai diem dich',now(),'Delivery Completed Successfully');
    end if;
end $$

-- Trigger 2
create trigger trg_update_driver_rating
after insert on delivery_orders
for each row
begin
    if new.status = 'Finished' then
        update shippers
        set rating = least(rating + 0.1, 5.0)
        where shipper_id = new.shipper_id;
    end if;
end $$
delimiter ;

-- PHẦN 6: STORED PROCEDURE (20 ĐIỂM)
delimiter $$
-- Câu 1
create procedure sp_check_payload_status(
    in p_vehicle_id int,
    out message varchar(50)
)
begin
    declare total_weight decimal(10,2);
    declare max_load int;

    select sum(s.actual_weight)
    into total_weight
    from delivery_orders d
    join shipments s on d.shipment_id = s.shipment_id
    where d.shipper_id = (
        select shipper_id from vehicle_details where vehicle_id = p_vehicle_id
    );

    select max_payload into max_load
    from vehicle_details
    where vehicle_id = p_vehicle_id;

    if total_weight > max_load then
        set message = 'Qua tai';
    elseif total_weight = max_load then
        set message = 'Day tai';
    else
        set message = 'An toan';
    end if;
end $$

-- Câu 2
create procedure sp_reassign_driver(
    in p_order_id int,
    in p_new_shipper_id int
)
begin
    declare exit handler for sqlexception
    begin
        rollback;
    end;

    start transaction;

    update delivery_orders
    set shipper_id = p_new_shipper_id
    where order_id = p_order_id;

    insert into delivery_log (order_id, current_location, log_time, note)
    values (p_order_id,'System',now(),'Driver Reassigned');

    commit;
end $$
delimiter ;