// src/controllers/adminController.js
const adminService = require('../services/adminService');

async function getTodayReservations(req, res, next) {
  try {
    const reservations = await adminService.getTodayReservations();
    res.json({ success: true, reservations });
  } catch (err) {
    next(err);
  }
}

async function getAllStudents(req, res, next) {
  try {
    const students = await adminService.getAllStudents();
    res.json({ success: true, students });
  } catch (err) {
    next(err);
  }
}

async function registerStudent(req, res, next) {
  try {
    const { fullName, studentId, rfidUid, class: studentClass, balance, pin } = req.body;
    
    if (!fullName || !studentId || !rfidUid) {
      return res.status(400).json({ success: false, message: 'Nom, Code Étudiant et UID RFID sont requis.' });
    }

    const newStudent = await adminService.createStudent({
      fullName,
      studentId,
      rfidUid,
      class: studentClass,
      balance,
      pin
    });

    res.status(201).json({ success: true, student: newStudent });
  } catch (err) {
    next(err);
  }
}

async function deleteStudent(req, res, next) {
  try {
    const { id } = req.params;
    await adminService.deleteStudent(id);
    res.json({ success: true, message: 'Étudiant supprimé avec succès.' });
  } catch (err) {
    next(err);
  }
}

async function updateStudent(req, res, next) {
  try {
    const { id } = req.params;
    const { fullName, studentId, rfidUid, class: studentClass, balance, pin, isCardValid } = req.body;

    const updatedStudent = await adminService.updateStudent(id, {
      fullName,
      studentId,
      rfidUid,
      class: studentClass,
      balance,
      pin,
      isCardValid
    });

    res.json({ success: true, student: updatedStudent });
  } catch (err) {
    next(err);
  }
}

module.exports = {
  getTodayReservations,
  getAllStudents,
  registerStudent,
  deleteStudent,
  updateStudent
};
