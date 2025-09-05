show tables;

-- patients table
create table Patients(
PatientId INT Primary Key
);

Alter table Patients
Add Name Varchar(100), 
Add DOB DATE,
Add Gender ENUM('Male', 'Female', 'Other'),
Add ContactInfo 	VARCHAR(150);

describe Patients;


INSERT INTO Patients(PatientID, Name, DOB, Gender, ContactInfo)
VALUES 
(1, 'Riya', '2002-05-15', 'Female', '9005246122'),
(2, 'Samar', '2000-06-11', 'Male', '9785246102'),
(3, 'Rohan', '2002-12-10', 'Male', '8975246122'),
(4, 'Anshi', '2004-02-12', 'Female', '9125246182'),
(5, 'Vansh', '2000-03-15', 'Male', '8935246120');

DESCRIBE Patients;
SELECT * FROM Patients;


-- doctors table
CREATE TABLE Doctors (
    DoctorID INT PRIMARY KEY AUTO_INCREMENT,
    Name VARCHAR(100),
    Specialty VARCHAR(100),
    AvailableSlots INT CHECK (AvailableSlots >= 0)
);

INSERT INTO Doctors (DoctorID, Name, Specialty, AvailableSlots)
VALUES
(1, 'Dr. John', 'Cardiologist', 5),
(2, 'Dr. Shreya', 'Gynecologist', 3),
(3, 'Dr. Mohit', 'Orthopedic', 4),
(4, 'Dr. Smith', 'Neurologist', 2),
(5, 'Dr. Rashmi', 'Cardiologist', 6);

SELECT * FROM Doctors;


-- Appointments Table
CREATE TABLE Appointments (
    AppointmentID INT PRIMARY KEY AUTO_INCREMENT,
    PatientID INT,
    DoctorID INT,
    AppointmentDate DATE,
    Status ENUM('Scheduled', 'Completed', 'Cancelled'),
    FOREIGN KEY (PatientID) REFERENCES Patients(PatientID),
    FOREIGN KEY (DoctorID) REFERENCES Doctors(DoctorID)
);


ALTER TABLE Appointments
MODIFY Status ENUM('Scheduled', 'Completed', 'Cancelled') DEFAULT 'Scheduled';

INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate)
VALUES 
(1, 1, '2025-09-10'),
(3, 2, '2025-09-11'),
(2, 5, '2025-09-11'),
(4, 3, '2025-09-12'),
(1, 2, '2025-09-12');

SELECT * FROM Appointments;



-- treatment table
-- cost depends on treatment type
CREATE TABLE TreatmentTypes (
    TreatmentTypeID INT PRIMARY KEY AUTO_INCREMENT,
    TreatmentName VARCHAR(100),
    Cost DECIMAL(10,2)
);

ALTER TABLE TreatmentTypes
RENAME COLUMN  TreatmentName TO TreatmentType;


CREATE TABLE Treatments (
    TreatmentID INT PRIMARY KEY AUTO_INCREMENT,
    AppointmentID INT,
    TreatmentTypeID INT,
    Notes TEXT,
    FOREIGN KEY (AppointmentID) REFERENCES Appointments(AppointmentID),
    FOREIGN KEY (TreatmentTypeID) REFERENCES TreatmentTypes(TreatmentTypeID)
);

INSERT INTO TreatmentTypes (TreatmentType, Cost)
VALUES
('X-Ray', 100.00),
('Blood Test', 50.00),
('MRI Scan', 500.00),
('Physiotherapy Session', 80.00),
('Vaccination', 30.00);

SELECT * FROM TreatmentTypes;

INSERT INTO Treatments (AppointmentID, TreatmentTypeID, Notes)
VALUES
(1, 1, 'Chest X-Ray requested for diagnosis.'),
(2, 2, 'Routine blood panel.'),
(2, 3, 'MRI scan for knee injury.'),
(4, 3, 'Post-surgery physiotherapy.'),
(5, 4, 'COVID-19 vaccine, first dose.');

select * from Treatments;

CREATE TABLE Billing (
    BillID INT PRIMARY KEY AUTO_INCREMENT,
    PatientID INT,
    TotalAmount DECIMAL(10,2),
    PaymentStatus ENUM('Pending', 'Paid') DEFAULT 'Pending',
    FOREIGN KEY (PatientID) REFERENCES Patients(PatientID)
);


INSERT INTO Billing (PatientID, TotalAmount)
VALUES 
(1, 150.00),
(2, 750.00),
(2, 350.00),
(3, 700.00),
(5, 300.00);

select * from Billing;

select * from Appointments;

ALTER TABLE Billing MODIFY PaymentStatus VARCHAR(20);
DESCRIBE Billing;

select * from Billing;




-- stored procedure1
DELIMITER //
CREATE DEFINER=`root`@`%` PROCEDURE `BookAppointment`(
    IN inputPatientID INT,
    IN inputDoctorID INT,
    IN inputDate DATE
)
BEGIN
    DECLARE available INT;

    -- Check if doctor has available slots
    SELECT AvailableSlots INTO available
    FROM Doctors
    WHERE DoctorID = inputDoctorID;

    -- If no slots, show error
    IF available <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Doctor not available.';
    ELSE
        -- Insert appointment
        INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate, Status)
        VALUES (inputPatientID, inputDoctorID, inputDate, 'Scheduled');

        -- Decrease available slots
        UPDATE Doctors
        SET AvailableSlots = AvailableSlots - 1
        WHERE DoctorID = inputDoctorID;
    END IF;
END


-- stored procedure2
DELIMITER //
CREATE PROCEDURE BookAppointment(
    IN inputPatientID INT,
    IN inputDoctorID INT,
    IN inputDate DATE
)
BEGIN
    DECLARE available INT;

    -- Check if doctor has available slots
    SELECT AvailableSlots INTO available
    FROM Doctors
    WHERE DoctorID = inputDoctorID;

    -- If no slots, show error
    IF available <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Doctor not available.';
    ELSE
        -- Insert appointment
        INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate, Status)
        VALUES (inputPatientID, inputDoctorID, inputDate, 'Scheduled');

        -- Decrease available slots
        UPDATE Doctors
        SET AvailableSlots = AvailableSlots - 1
        WHERE DoctorID = inputDoctorID;
    END IF;
END//
DELIMITER ;



-- checking stored procedures-- 
CALL BookAppointment(1, 2, '2025-09-10');
CALL GenerateBill(1); 






-- trigger1 for appointments
DELIMITER $$

CREATE TRIGGER DecrementAvailableSlots
AFTER INSERT ON Appointments
FOR EACH ROW
BEGIN
    UPDATE Doctors
    SET AvailableSlots = AvailableSlots - 1
    WHERE DoctorID = NEW.DoctorID
      AND AvailableSlots > 0;
      END IF
END//

DELIMITER ;

INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate)
VALUES 
(1, 1, '2025-09-10');

select * from Doctors;






-- trigger2 for billing
DELIMITER $$

CREATE TRIGGER UpdateBilling
AFTER INSERT ON Treatments
FOR EACH ROW
BEGIN
    DECLARE patientID INT;
    DECLARE totalCost DECIMAL(10,2);

    -- Get patient ID from Appointment
    SELECT PatientID INTO patientID
    FROM Appointments
    WHERE AppointmentID = NEW.AppointmentID;

    -- Calculate total cost of all treatments for this patient
    SELECT IFNULL(SUM(tt.Cost), 0) INTO totalCost
    FROM Treatments t
    JOIN TreatmentTypes tt ON t.TreatmentTypeID = tt.TreatmentTypeID
    JOIN Appointments a ON t.AppointmentID = a.AppointmentID
    WHERE a.PatientID = patientID;

    -- Update the latest unpaid bill for the patient
    UPDATE Billing
    SET TotalAmount = totalCost
    WHERE PatientID = patientID
      AND PaymentStatus = 'Unpaid'
    ORDER BY BillID DESC
    LIMIT 1;
END$$

DELIMITER ;


INSERT INTO Treatments (AppointmentID, TreatmentTypeID, Notes)
VALUES
(1, 3, 'Chest X-Ray requested for diagnosis.');
 select * from Billing;

SHOW TRIGGERS;
drop trigger UpdateBilling;


DELIMITER $$
 
CREATE TRIGGER UpdateBilling
AFTER INSERT ON Treatments
FOR EACH ROW
BEGIN
    DECLARE total_amount DECIMAL(10,2);
    DECLARE p_patient_id INT;
 
    SELECT PatientID INTO p_patient_id
    FROM Appointments
    WHERE AppointmentID = NEW.AppointmentID;
 
    SELECT SUM(tt.Cost) INTO total_amount
    FROM Treatments t
    JOIN Appointments a ON t.AppointmentID = a.AppointmentID
    JOIN TreatmentTypes tt ON t.TreatmentTypeID = tt.TreatmentTypeID
    WHERE a.PatientID = p_patient_id;
 
    UPDATE Billing
    SET TotalAmount = total_amount
    WHERE PatientID = p_patient_id;
END $$
 
DELIMITER ;
 
INSERT INTO Treatments (AppointmentID, TreatmentTypeID, Notes) VALUES
(1, 1, 'Chest area x-ray due to persistent cough');
 
select * from Billing;




-- transaction-
DELIMITER $$
START TRANSACTION;

-- Step 1: Check if doctor has available slots
SELECT AvailableSlots INTO @slots
FROM Doctors
WHERE DoctorID = 1
FOR UPDATE;

-- Step 2: If no slots, rollback
IF @slots <= 0 THEN
    ROLLBACK;
ELSE
    -- Step 3: Insert into Appointments
    INSERT INTO Appointments (PatientID, DoctorID, AppointmentDate, Status)
    VALUES (2, 1, '2025-09-06', 'Scheduled');

    -- Step 4: Get Appointment ID
    SET @appointmentID = LAST_INSERT_ID();

    -- Step 5: Insert into Treatments
    INSERT INTO Treatments (AppointmentID, TreatmentTypeID, Notes)
    VALUES (@appointmentID, 3, 'Assigned MRI scan');

    -- Step 6: Decrease doctor's available slots
    UPDATE Doctors
    SET AvailableSlots = AvailableSlots - 1
    WHERE DoctorID = 1;

    -- Step 7: If everything is okay, commit
    COMMIT;
END IF;
DELIMITER;




-- QUERIES:

-- QUERY1:
SELECT 
    a.AppointmentID, a.AppointmentDate, a.Status, 
    p.PatientID, p.Name AS NameOfPatient,
    d.DoctorID, d.Name AS NameOfDoctor, d.Specialty
FROM Appointments a
JOIN Patients p ON a.PatientID = p.PatientID
JOIN Doctors d ON a.DoctorID = d.DoctorID
ORDER BY a.AppointmentDate;



-- QUERY2-
SELECT 
    p.PatientID, p.Name AS PatientName,
    SUM(b.TotalAmount) AS TotalAmount
FROM Billing b
JOIN Patients p ON b.PatientID = p.PatientID
GROUP BY p.PatientID, p.Name
ORDER BY TotalAmount DESC;

-- QUERY3-
SELECT 
    t.TreatmentID, tt.TreatmentType, t.AppointmentID,
    a.AppointmentDate, 
    p.PatientID, p.Name AS PatientName,
    d.DoctorID, d.Name AS DoctorName
FROM Treatments t
JOIN TreatmentTypes tt ON t.TreatmentTypeID = tt.TreatmentTypeID
JOIN Appointments a ON t.AppointmentID = a.AppointmentID
JOIN Doctors d ON a.DoctorID = d.DoctorID
JOIN Patients p ON a.PatientID = p.PatientID
WHERE d.DoctorID = 2  
ORDER BY a.AppointmentDate;


