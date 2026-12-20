`timescale 1ns/1ps

module memory (
    input  logic                     clk     ,
    input  logic                     reset   ,
    input  logic                     valid   ,
    input  logic                     write_en,
    input  logic [7:0] address ,
    input  logic [31:0] data_in ,
    output logic [31:0] data_out,
    output logic                     ready
);

    logic [31:0] reg_file [0:255];
    assign ready = 1'b1;

    always_ff @(posedge clk) begin
        if (reset) begin
            // Azzera tutto il register file al reset
            foreach (reg_file[i])
                reg_file[i] <= 32'h0;

            data_out <= 32'h0;

        end else begin

            if (valid) begin
                if (write_en) begin
                    reg_file[address] <= data_in;
                    data_out          <= 32'h0;

                end else begin
                    data_out <= reg_file[address];
                end
            end

        end
    end

endmodule : memory
