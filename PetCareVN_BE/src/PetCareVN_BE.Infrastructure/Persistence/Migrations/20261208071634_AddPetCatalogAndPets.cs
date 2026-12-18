using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

#pragma warning disable CA1814 // Prefer jagged arrays over multidimensional

namespace PetCareVN_BE.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddPetCatalogAndPets : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "MedicalRecordTypes",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    Code = table.Column<string>(type: "character varying(30)", maxLength: 30, nullable: false),
                    Name = table.Column<string>(type: "character varying(100)", maxLength: 100, nullable: false),
                    IconUrl = table.Column<string>(type: "character varying(500)", maxLength: 500, nullable: true),
                    ColorHex = table.Column<string>(type: "character varying(20)", maxLength: 20, nullable: true),
                    DisplayOrder = table.Column<int>(type: "integer", nullable: false, defaultValue: 0),
                    Status = table.Column<string>(type: "character varying(20)", maxLength: 20, nullable: false, defaultValue: "Active"),
                    CreatedAt = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
                    UpdatedAt = table.Column<DateTime>(type: "timestamp with time zone", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_MedicalRecordTypes", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "PetSpecies",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    Code = table.Column<string>(type: "character varying(30)", maxLength: 30, nullable: false),
                    Name = table.Column<string>(type: "character varying(100)", maxLength: 100, nullable: false),
                    IconUrl = table.Column<string>(type: "character varying(500)", maxLength: 500, nullable: true),
                    DisplayOrder = table.Column<int>(type: "integer", nullable: false, defaultValue: 0),
                    Status = table.Column<string>(type: "character varying(20)", maxLength: 20, nullable: false, defaultValue: "Active"),
                    CreatedAt = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
                    UpdatedAt = table.Column<DateTime>(type: "timestamp with time zone", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_PetSpecies", x => x.Id);
                });

            migrationBuilder.CreateTable(
                name: "PetBreeds",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    SpeciesId = table.Column<Guid>(type: "uuid", nullable: false),
                    Name = table.Column<string>(type: "character varying(100)", maxLength: 100, nullable: false),
                    DisplayOrder = table.Column<int>(type: "integer", nullable: false, defaultValue: 0),
                    Status = table.Column<string>(type: "character varying(20)", maxLength: 20, nullable: false, defaultValue: "Active"),
                    CreatedAt = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
                    UpdatedAt = table.Column<DateTime>(type: "timestamp with time zone", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_PetBreeds", x => x.Id);
                    table.ForeignKey(
                        name: "FK_PetBreeds_PetSpecies_SpeciesId",
                        column: x => x.SpeciesId,
                        principalTable: "PetSpecies",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                });

            migrationBuilder.CreateTable(
                name: "Pets",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    UserId = table.Column<Guid>(type: "uuid", nullable: false),
                    BreedId = table.Column<Guid>(type: "uuid", nullable: false),
                    CustomBreedName = table.Column<string>(type: "character varying(100)", maxLength: 100, nullable: true),
                    Name = table.Column<string>(type: "character varying(100)", maxLength: 100, nullable: false),
                    Gender = table.Column<string>(type: "character varying(20)", maxLength: 20, nullable: false, defaultValue: "Unknown"),
                    DateOfBirth = table.Column<DateOnly>(type: "date", nullable: true),
                    IsBirthDateEstimated = table.Column<bool>(type: "boolean", nullable: false, defaultValue: false),
                    WeightKg = table.Column<decimal>(type: "numeric(5,2)", precision: 5, scale: 2, nullable: true),
                    IsNeutered = table.Column<bool>(type: "boolean", nullable: false, defaultValue: false),
                    Allergies = table.Column<string>(type: "character varying(500)", maxLength: 500, nullable: true),
                    MedicalConditions = table.Column<string>(type: "character varying(1000)", maxLength: 1000, nullable: true),
                    AvatarUrl = table.Column<string>(type: "character varying(500)", maxLength: 500, nullable: true),
                    Status = table.Column<string>(type: "character varying(20)", maxLength: 20, nullable: false, defaultValue: "Active"),
                    DeletedAt = table.Column<DateTime>(type: "timestamp with time zone", nullable: true),
                    CreatedAt = table.Column<DateTime>(type: "timestamp with time zone", nullable: false),
                    UpdatedAt = table.Column<DateTime>(type: "timestamp with time zone", nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Pets", x => x.Id);
                    table.ForeignKey(
                        name: "FK_Pets_PetBreeds_BreedId",
                        column: x => x.BreedId,
                        principalTable: "PetBreeds",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Restrict);
                    table.ForeignKey(
                        name: "FK_Pets_Users_UserId",
                        column: x => x.UserId,
                        principalTable: "Users",
                        principalColumn: "Id",
                        onDelete: ReferentialAction.Cascade);
                });

            migrationBuilder.InsertData(
                table: "MedicalRecordTypes",
                columns: new[] { "Id", "Code", "ColorHex", "CreatedAt", "DisplayOrder", "IconUrl", "Name", "UpdatedAt" },
                values: new object[,]
                {
                    { new Guid("33333333-3333-3333-3333-333333333301"), "VACCINATION", "#22C55E", new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 1, null, "Tiêm phòng", null },
                    { new Guid("33333333-3333-3333-3333-333333333302"), "DEWORMING", "#F59E0B", new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 2, null, "Tẩy giun", null },
                    { new Guid("33333333-3333-3333-3333-333333333303"), "CHECKUP", "#3B82F6", new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 3, null, "Khám bệnh", null },
                    { new Guid("33333333-3333-3333-3333-333333333304"), "SURGERY", "#EF4444", new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 4, null, "Phẫu thuật", null },
                    { new Guid("33333333-3333-3333-3333-333333333305"), "OTHER", "#6B7280", new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 5, null, "Khác", null }
                });

            migrationBuilder.InsertData(
                table: "PetSpecies",
                columns: new[] { "Id", "Code", "CreatedAt", "DisplayOrder", "IconUrl", "Name", "UpdatedAt" },
                values: new object[,]
                {
                    { new Guid("11111111-1111-1111-1111-111111111101"), "DOG", new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 1, null, "Chó", null },
                    { new Guid("11111111-1111-1111-1111-111111111102"), "CAT", new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 2, null, "Mèo", null }
                });

            migrationBuilder.InsertData(
                table: "PetBreeds",
                columns: new[] { "Id", "CreatedAt", "DisplayOrder", "Name", "SpeciesId", "UpdatedAt" },
                values: new object[,]
                {
                    { new Guid("22222222-2222-2222-2222-222222220101"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 1, "Poodle", new Guid("11111111-1111-1111-1111-111111111101"), null },
                    { new Guid("22222222-2222-2222-2222-222222220102"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 2, "Corgi", new Guid("11111111-1111-1111-1111-111111111101"), null },
                    { new Guid("22222222-2222-2222-2222-222222220103"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 3, "Phốc sóc (Pomeranian)", new Guid("11111111-1111-1111-1111-111111111101"), null },
                    { new Guid("22222222-2222-2222-2222-222222220104"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 4, "Shiba Inu", new Guid("11111111-1111-1111-1111-111111111101"), null },
                    { new Guid("22222222-2222-2222-2222-222222220105"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 5, "Golden Retriever", new Guid("11111111-1111-1111-1111-111111111101"), null },
                    { new Guid("22222222-2222-2222-2222-222222220106"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 6, "Husky", new Guid("11111111-1111-1111-1111-111111111101"), null },
                    { new Guid("22222222-2222-2222-2222-222222220107"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 7, "Alaska", new Guid("11111111-1111-1111-1111-111111111101"), null },
                    { new Guid("22222222-2222-2222-2222-222222220108"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 8, "Pug", new Guid("11111111-1111-1111-1111-111111111101"), null },
                    { new Guid("22222222-2222-2222-2222-222222220109"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 9, "Chihuahua", new Guid("11111111-1111-1111-1111-111111111101"), null },
                    { new Guid("22222222-2222-2222-2222-222222220110"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 10, "Becgie (German Shepherd)", new Guid("11111111-1111-1111-1111-111111111101"), null },
                    { new Guid("22222222-2222-2222-2222-222222220111"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 98, "Chó ta / Lai", new Guid("11111111-1111-1111-1111-111111111101"), null },
                    { new Guid("22222222-2222-2222-2222-222222220112"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 99, "Khác", new Guid("11111111-1111-1111-1111-111111111101"), null },
                    { new Guid("22222222-2222-2222-2222-222222220201"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 1, "Mèo Anh lông ngắn (ALN)", new Guid("11111111-1111-1111-1111-111111111102"), null },
                    { new Guid("22222222-2222-2222-2222-222222220202"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 2, "Mèo Anh lông dài (ALD)", new Guid("11111111-1111-1111-1111-111111111102"), null },
                    { new Guid("22222222-2222-2222-2222-222222220203"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 3, "Mèo Ba Tư", new Guid("11111111-1111-1111-1111-111111111102"), null },
                    { new Guid("22222222-2222-2222-2222-222222220204"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 4, "Mèo tai cụp (Scottish Fold)", new Guid("11111111-1111-1111-1111-111111111102"), null },
                    { new Guid("22222222-2222-2222-2222-222222220205"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 5, "Mèo Munchkin", new Guid("11111111-1111-1111-1111-111111111102"), null },
                    { new Guid("22222222-2222-2222-2222-222222220206"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 6, "Mèo Ragdoll", new Guid("11111111-1111-1111-1111-111111111102"), null },
                    { new Guid("22222222-2222-2222-2222-222222220207"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 7, "Mèo Sphynx", new Guid("11111111-1111-1111-1111-111111111102"), null },
                    { new Guid("22222222-2222-2222-2222-222222220208"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 98, "Mèo ta / Mướp / Tam thể", new Guid("11111111-1111-1111-1111-111111111102"), null },
                    { new Guid("22222222-2222-2222-2222-222222220209"), new DateTime(2026, 12, 8, 0, 0, 0, 0, DateTimeKind.Utc), 99, "Khác", new Guid("11111111-1111-1111-1111-111111111102"), null }
                });

            migrationBuilder.CreateIndex(
                name: "IX_MedicalRecordTypes_Code",
                table: "MedicalRecordTypes",
                column: "Code",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_MedicalRecordTypes_Name",
                table: "MedicalRecordTypes",
                column: "Name",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_MedicalRecordTypes_Status_DisplayOrder",
                table: "MedicalRecordTypes",
                columns: new[] { "Status", "DisplayOrder" });

            migrationBuilder.CreateIndex(
                name: "IX_PetBreeds_SpeciesId_Name",
                table: "PetBreeds",
                columns: new[] { "SpeciesId", "Name" },
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_PetBreeds_SpeciesId_Status_DisplayOrder",
                table: "PetBreeds",
                columns: new[] { "SpeciesId", "Status", "DisplayOrder" });

            migrationBuilder.CreateIndex(
                name: "IX_Pets_BreedId",
                table: "Pets",
                column: "BreedId");

            migrationBuilder.CreateIndex(
                name: "IX_Pets_UserId_Status",
                table: "Pets",
                columns: new[] { "UserId", "Status" });

            migrationBuilder.CreateIndex(
                name: "IX_PetSpecies_Code",
                table: "PetSpecies",
                column: "Code",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_PetSpecies_Name",
                table: "PetSpecies",
                column: "Name",
                unique: true);

            migrationBuilder.CreateIndex(
                name: "IX_PetSpecies_Status_DisplayOrder",
                table: "PetSpecies",
                columns: new[] { "Status", "DisplayOrder" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "MedicalRecordTypes");

            migrationBuilder.DropTable(
                name: "Pets");

            migrationBuilder.DropTable(
                name: "PetBreeds");

            migrationBuilder.DropTable(
                name: "PetSpecies");
        }
    }
}
