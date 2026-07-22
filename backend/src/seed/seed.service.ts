import { Injectable, OnModuleInit } from '@nestjs/common';
import { InjectModel } from '@nestjs/mongoose';
import { Model, Types } from 'mongoose';
import * as bcrypt from 'bcrypt';
import { User, UserDocument } from '../users/schemas/user.schema';
import { Project, ProjectDocument } from '../projects/schemas/project.schema';
import { UserRole, ProjectStatus, UserApprovalStatus } from '../common/enums';
import { loadProjectsFromExcel, resolveExcelPath } from './excel-loader';

@Injectable()
export class SeedService implements OnModuleInit {
  constructor(
    @InjectModel(User.name) private userModel: Model<UserDocument>,
    @InjectModel(Project.name) private projectModel: Model<ProjectDocument>,
  ) {}

  async onModuleInit() {
    await this.migrateApprovalStatus();
    const doctor = await this.seedUsers();
    await this.seedProjectsFromExcel(doctor._id);
  }

  private async migrateApprovalStatus() {
    await this.userModel.updateMany(
      {
        $or: [
          { approvalStatus: { $exists: false } },
          { approvalStatus: null },
        ],
      },
      { $set: { approvalStatus: UserApprovalStatus.APPROVED } },
    );
  }

  private async seedUsers(): Promise<UserDocument> {
    const existingDoctor = await this.userModel.findOne({
      email: 'doctor@ebla.edu',
    });
    if (existingDoctor) return existingDoctor;

    const doctorPass = await bcrypt.hash('doctor123', 10);
    const studentPass = await bcrypt.hash('student123', 10);

    const doctor = await this.userModel.create({
      name: 'د. إياد هلالي',
      email: 'doctor@ebla.edu',
      password: doctorPass,
      role: UserRole.DOCTOR,
      department: 'هندسة المعلوماتية',
      approvalStatus: UserApprovalStatus.APPROVED,
    });

    await this.userModel.create({
      name: 'جميلة شهابي',
      email: 'student@ebla.edu',
      password: studentPass,
      role: UserRole.STUDENT,
      department: 'هندسة المعلوماتية',
      studentId: '2021001',
      approvalStatus: UserApprovalStatus.APPROVED,
    });

    const extraStudents = [
      { name: 'أحمد إسماعيل', email: 'ahmad@ebla.edu', studentId: '2021002' },
      { name: 'يوسف فضاية', email: 'youssef@ebla.edu', studentId: '2021003' },
      { name: 'سارة العلي', email: 'sara@ebla.edu', studentId: '2021004' },
      { name: 'محammad الحسن', email: 'mohammad@ebla.edu', studentId: '2021005' },
    ];
    for (const s of extraStudents) {
      await this.userModel.create({
        ...s,
        password: studentPass,
        role: UserRole.STUDENT,
        department: 'هندسة المعلوماتية',
        approvalStatus: UserApprovalStatus.APPROVED,
      });
    }

    await this.userModel.create({
      name: 'د. هنادي جاديبة',
      email: 'doctor2@ebla.edu',
      password: doctorPass,
      role: UserRole.DOCTOR,
      department: 'هندسة المعلوماتية',
      approvalStatus: UserApprovalStatus.APPROVED,
    });

    console.log('✅ Users seeded');
    console.log('   Doctor: doctor@ebla.edu / doctor123');
    console.log('   Student: student@ebla.edu / student123');

    return doctor;
  }

  private async seedProjectsFromExcel(doctorId: Types.ObjectId) {
    const forceReseed = process.env.SEED_FORCE === 'true';
    const count = await this.projectModel.countDocuments();

    if (count > 0 && !forceReseed) {
      console.log(`ℹ️  Projects already exist (${count}). Set SEED_FORCE=true to re-import from Excel.`);
      return;
    }

    if (forceReseed && count > 0) {
      await this.projectModel.deleteMany({});
      console.log('🔄 Cleared existing projects for re-seed');
    }

    const excelPath = resolveExcelPath();
    const rows = loadProjectsFromExcel(excelPath, ProjectStatus.COMPLETED);

    if (!rows.length) {
      console.warn('⚠️  No projects found in Excel file');
      return;
    }

    await this.projectModel.insertMany(
      rows.map((row) => ({
        ...row,
        createdBy: doctorId,
        lockedBy: doctorId,
      })),
    );

    console.log(`✅ Imported ${rows.length} projects from ${excelPath}`);
    console.log('   Status: completed (منجزة)');
  }
}
