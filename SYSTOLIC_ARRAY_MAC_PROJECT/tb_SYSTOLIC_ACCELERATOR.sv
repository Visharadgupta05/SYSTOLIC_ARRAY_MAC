`timescale 1ns / 1ps

module tb_SYSTOLIC_ACCELERATOR;

    reg clk;
    reg reset_n;

    reg config_write;
    reg [1:0] config_address;
    reg [31:0] config_data;

    reg signed [3:0] input_data [7:0];
    reg signed [3:0] weight_data [7:0];

    wire signed [10:0] C0 [7:0];
    wire signed [10:0] C1 [7:0];
    wire signed [10:0] C2 [7:0];
    wire signed [10:0] C3 [7:0];
    wire signed [10:0] C4 [7:0];
    wire signed [10:0] C5 [7:0];
    wire signed [10:0] C6 [7:0];
    wire signed [10:0] C7 [7:0];

    wire ready, busy, done;
    wire activation_enable;
    wire output_mem_write;
    wire [2:0] output_address;

    integer A [0:7][0:7];
    integer B [0:7][0:7];
    integer EXPECTED [0:7][0:7];

    integer i, j, k;
    integer result;
    integer errors;

    integer file_handle;

    // DUT instantiation
    SYSTOLIC_ACCELERATOR_TOP DUT (
        .clk(clk),
        .reset_n(reset_n),

        .config_write(config_write),
        .config_address(config_address),
        .config_data(config_data),

        .input_data(input_data),
        .weight_data(weight_data),

        .C0(C0), .C1(C1),
        .C2(C2), .C3(C3),
        .C4(C4), .C5(C5),
        .C6(C6), .C7(C7),

        .ready(ready),
        .busy(busy),
        .done(done),

        .activation_enable(activation_enable),
        .output_mem_write(output_mem_write),
        .output_address(output_address)
    );

    // Clock generation
    always #5 clk = ~clk;


    // Task to read output matrix
    task get_result;
        input integer row;
        input integer col;
        output integer value;

        begin
            case(row)
                0: value = C0[col];
                1: value = C1[col];
                2: value = C2[col];
                3: value = C3[col];
                4: value = C4[col];
                5: value = C5[col];
                6: value = C6[col];
                7: value = C7[col];
                default: value = 0;
            endcase
        end
    endtask


    initial begin

        clk = 0;
        reset_n = 0;

        config_write = 0;
        config_address = 0;
        config_data = 0;

        errors = 0;

        // Initialize input arrays
        for (i = 0; i < 8; i = i + 1) begin
            input_data[i] = 0;
            weight_data[i] = 0;
        end


        // Initialize matrices A and B
        for (i = 0; i < 8; i = i + 1) begin
            for (j = 0; j < 8; j = j + 1) begin

                A[i][j] = ((i+j)%5)-2;
                B[i][j] = ((2*i+j)%5)-2;

            end
        end


        // Calculate expected matrix multiplication
        for (i = 0; i < 8; i = i + 1) begin
            for (j = 0; j < 8; j = j + 1) begin

                EXPECTED[i][j] = 0;

                for (k = 0; k < 8; k = k + 1) begin
                    EXPECTED[i][j] =
                        EXPECTED[i][j] + A[i][k] * B[k][j];
                end

            end
        end


        // Reset
        repeat(5) @(posedge clk);

        @(negedge clk);
        reset_n = 1;


        // Enable activation bit
        @(negedge clk);

        config_address = 2'b01;
        config_data = 32'd1;
        config_write = 1;

        @(negedge clk);
        config_write = 0;


        // Start accelerator
        @(negedge clk);

        config_address = 2'b00;
        config_data = 32'd1;
        config_write = 1;

        @(negedge clk);
        config_write = 0;


        // Wait for memory loading
        wait(DUT.input_mem_write == 1'b1);


        // Load A row-wise and B column-wise
        for (i = 0; i < 8; i = i + 1) begin

            @(negedge clk);

            for (j = 0; j < 8; j = j + 1) begin
                input_data[j] = A[i][j];
                weight_data[j] = B[j][i];
            end

        end


        // Wait for accelerator completion
        wait(done == 1'b1);

        #10;


        // Display activation status
        $display("\nActivation Enable = %b", activation_enable);


        // Display output matrix
        $display("\n========== OUTPUT MATRIX (8x8) ==========");

        for (i = 0; i < 8; i = i + 1) begin

            for (j = 0; j < 8; j = j + 1) begin
                get_result(i, j, result);
                $write("%8d", result);
            end

            $display("");

        end

        $display("=========================================");


        // Export activation bit and matrix to file
         file_handle = $fopen("C:/Users/visha/OneDrive/Documents/output_matrix.txt", "w");

        if (file_handle == 0) begin

            $display("ERROR: Could not create output_matrix.txt");

        end
        else begin

            // First line contains activation enable
            $fdisplay(file_handle, "%0d", activation_enable);

            // Write output matrix
            for (i = 0; i < 8; i = i + 1) begin

                for (j = 0; j < 8; j = j + 1) begin

                    get_result(i, j, result);

                    $fwrite(file_handle, "%0d ", result);

                end

                $fdisplay(file_handle, "");

            end

            $fclose(file_handle);

            $display("\nOutput matrix exported successfully!");
            $display("File: output_matrix.txt");

        end


        // Compare hardware output with expected output
        for (i = 0; i < 8; i = i + 1) begin

            for (j = 0; j < 8; j = j + 1) begin

                get_result(i, j, result);

                if (result !== EXPECTED[i][j]) begin

                    errors = errors + 1;

                    $display(
                        "Mismatch [%0d][%0d]: Actual=%0d Expected=%0d",
                        i, j, result, EXPECTED[i][j]
                    );

                end

            end

        end


        // Final status
        if (errors == 0)
            $display("\nTEST PASSED!");

        else
            $display("\nTEST FAILED! Errors = %0d", errors);


        $finish;

    end


    // Simulation timeout
    initial begin

        #100000;

        $display("ERROR: Simulation timeout!");

        $finish;

    end

endmodule
