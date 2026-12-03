CREATE TABLE SUPPLIERS(
    SupplierID varchar(36) PRIMARY KEY, 
    Name varchar(30) NOT NULL, 
    ContactRepresentative varchar(30) NOT NULL, 
    Phone varchar(10) NOT NULL, 
    Email varchar(100) NOT NULL, 
    City varchar(30) NOT NULL, 
    State varchar(30) NOT NULL
);

CREATE TABLE PRODUCT_DETAILS(
    SupplierID varchar(36), 
    ProductID varchar(36), 
    WholesalePrice DECIMAL(10,2) NOT NULL,
    LeadTime varchar(30) NOT NULL,

    PRIMARY KEY (SupplierID, ProductID)
    -- FOREIGN KEY (SupplierID) REFERENCES SUPPLIERS(SupplierID),
    -- FOREIGN KEY (ProductID) REFERENCES PRODUCTS(ProductID)
);

CREATE TABLE PRODUCTS(
    ProductID varchar(36) PRIMARY KEY, 
    SKU varchar(30) NOT NULL UNIQUE, 
    Name varchar(30) NOT NULL, 
    Category ENUM('Bike', 'Drivetrain', 'Tires & Tubes', 'Brakes', 'Helmet', 'Accessory') NOT NULL, 
    Brand varchar(30) NOT NULL, 
    RetailPrice Decimal(10,2) NOT NULL, 
    UnitCost DECIMAL(10,2) NOT NULL, 
    InventoryCount int(10) NOT NULL, 
    ReorderPoint int(10) NOT NULL,

    CONSTRAINT retail_price_margin CHECK(RetailPrice >= UnitCost)
);

CREATE TABLE LINE_ITEMS(
    ProductID varchar(36), 
    RetailTicket varchar(36), 
    Quantity int(10) NOT NULL, 
    UnitPriceCharged DECIMAL(10,2) NOT NULL,

    PRIMARY KEY (ProductID, RetailTicket)
    -- FOREIGN KEY (ProductID) REFERENCES PRODUCTS(ProductID),
    -- FOREIGN KEY (RetailTicket) REFERENCES RETAIL_SALES(RetailTicketID)
);

CREATE TABLE RETAIL_SALES(
    RetailTicketID varchar(36) PRIMARY KEY, 
    PaymentID varchar(36), 
    EmployeeID varchar(36) NOT NULL, 
    CustomerID varchar(36), 
    DateTime DATETIME NOT NULL, 
    Description varchar(255)
    
    -- FOREIGN KEY (EmployeeID) REFERENCES EMPLOYEES(EmployeeID)
    -- FOREIGN KEY (PaymentID) REFERENCES PAYMENTS(PaymentID),
    -- FOREIGN KEY (CustomerID) REFERENCES CUSTOMERS(CustomerID)
);

CREATE TABLE PAYMENTS(
    PaymentID varchar(36) PRIMARY KEY, 
    Date DATE, 
    Tax DECIMAL(10,2) NOT NULL, 
    DiscountTotal DECIMAL(10,2) NOT NULL, 
    TotalAmount DECIMAL(10,2) NOT NULL, 
    Method ENUM('Cash', 'Card', 'Gift Card') NOT NULL, 
    Status ENUM('Partial', 'Deferred', 'Paid-in-full') NOT NULL,

    -- FOREIGN KEY (CustomerID) REFERENCES CUSTOMERS(CustomerID)

    CONSTRAINT pay_margin CHECK (DiscountTotal < Tax + TotalAmount)
);

CREATE TABLE EMPLOYEES(
    EmployeeID varchar(36) PRIMARY KEY, 
    Name varchar(30) NOT NULL, 
    Role ENUM('Sales' , ' Mechanic', 'Manager') NOT NULL, 
    HireDate DATE NOT NULL, 
    HourlyWage DECIMAL(10,2) NOT NULL
);

CREATE TABLE CUSTOMERS(
    CustomerID varchar(36) PRIMARY KEY, 
    FirstName varchar(30) NOT NULL, 
    LastName varchar(30) NOT NULL, 
    Phone varchar(10) NOT NULL UNIQUE, 
    Email varchar(30) NOT NULL UNIQUE, 
    JoinDate DATE NOT NULL
);

CREATE TABLE SERVICE_MENU(
    ServiceType varchar(30) PRIMARY KEY, 
    ServiceCost DECIMAL(10,2) NOT NULL
);

CREATE TABLE LABOR_ITEMS(
    LaborItemID varchar(36) PRIMARY KEY, 
    ServiceTicketID varchar(36) NOT NULL, 
    ServiceType varchar(30) NOT NULL,
    LaborPriceCharged DECIMAL(10,2) NOT NULL DEFAULT 0.00
    
    -- FOREIGN KEY (ServiceType) REFERENCES SERVICE_MENU(ServiceType),
    -- FOREIGN KEY (ServiceTicketID) REFERENCES SERVICE_TICKETS(ServiceTicketID)
);

CREATE TABLE SERVICE_PARTS(
    ServicePartID varchar(36) PRIMARY KEY, 
    ProductID varchar(36) NOT NULL, 
    ServiceTicketID varchar(36) NOT NULL, 
    Quantity int(10) NOT NULL, 
    UnitPriceCharged DECIMAL(10,2) NOT NULL

    -- FOREIGN KEY (ProductID) REFERENCES PRODUCTS(ProductID),
    -- FOREIGN KEY (ServiceTicket) REFERENCES SERVICE_TICKETS(ServiceTicket)
);

CREATE TABLE SERVICE_TICKETS(
    ServiceTicketID varchar(36) PRIMARY KEY, 
    FrameSerialNumber varchar(36) NOT NULL, 
    PaymentID varchar(36), 
    EmployeeID varchar(36) NOT NULL, 
    TicketDate DATE NOT NULL, 
    ExpectedDeliveryDate DATE NOT NULL, 
    DeliveryDate DATE,
    Description varchar(255), 
    Status ENUM('Received', 'In Progress', 'Waiting on Parts', 'Ready for Pickup', 'Picked Up') NOT NULL, 
    

    -- FOREIGN KEY (FrameSerialNumber) REFERENCES CUSTOMER_BIKES(FrameSerialNumber),
    -- FOREIGN KEY (PaymentID) REFERENCES PAYMENTS(PaymentID),
    -- FOREIGN KEY (EmployeeID) REFERENCES EMPLOYEES(EmployeeID)
    
    CONSTRAINT date_margins CHECK (TicketDate <= ExpectedDeliveryDate AND (DeliveryDate IS NULL OR TicketDate <= DeliveryDate))
);

CREATE TABLE CUSTOMER_BIKES(
    FrameSerialNumber varchar(36) PRIMARY KEY, 
    CustomerID varchar(36) NOT NULL, 
    Make varchar(255) NOT NULL, 
    Model varchar(255) NOT NULL, 
    Year YEAR, 
    Color varchar(50), 
    FrameSize varchar(32) NOT NULL

    -- FOREIGN KEY (CustomerID) REFERENCES CUSTOMERS(CustomerID)
);
