using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace BuildingManagement.Data.Migrations
{
    /// <inheritdoc />
    public partial class LinkTankerExpense : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "WaterTankerId",
                table: "Expenses",
                type: "INTEGER",
                nullable: true);

            migrationBuilder.CreateIndex(
                name: "IX_Expenses_WaterTankerId",
                table: "Expenses",
                column: "WaterTankerId",
                unique: true,
                filter: "\"WaterTankerId\" IS NOT NULL");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_Expenses_WaterTankerId",
                table: "Expenses");

            migrationBuilder.DropColumn(
                name: "WaterTankerId",
                table: "Expenses");
        }
    }
}
