--
--  File Name:         bmp_pack.vhd
--
--  Maintainer:        Eamon Murphy
--      Based on  Louis Adriaens's videobus test module
--      Modified to use AXI Stream interface
--
--  Description:
--     Bitmap logger
--
--
-----------------------------------------------------------------


--------------------------------------------------------------------------------
-- Library declaration
--------------------------------------------------------------------------------
library ieee;
   use ieee.std_logic_1164.all;
   use ieee.numeric_std.all;
   use std.textio.all ;
   use ieee.std_logic_textio.all ;

library work;
    use work.bmplibpack.all;
--------------------------------------------------------------------------------
-- Entity declaration
--------------------------------------------------------------------------------

entity axis_write_bmp_file is
generic(
   output_file       : string  := "results/result_";
   g_num_of_frames   : integer := 4;
   VIDEO_WIDTH        : natural := 64;
   VIDEO_HEIGHT        : natural := 64;
   NUM_DATA_STREAMS : natural := 1
   );
port(
      axi_clk_i  : in   std_logic;
      tvalid_i   : in   std_logic;
      tlast_i    : in   std_logic;
      tuser_i    : in   std_logic;
      tdata      : in  VideoDataArray(0 to NUM_DATA_STREAMS-1)(23 downto 0)
   );
end axis_write_bmp_file;

--------------------------------------------------------------------------------
-- Architecture declaration
--------------------------------------------------------------------------------
   
architecture arch_write_bmp_file of axis_write_bmp_file is
begin
    process
        file pic_file             : T_PICFILE;
        variable file_status      : FILE_OPEN_STATUS;
        variable bmp_record       : R_bmp;
        variable pixel            : T_3BYTE;
        variable pixelCount : integer;
        variable lineCount : integer;
    begin
        -- init file now with fixed zises, but later size can come from generics
        bmp_record.picsize   := (VIDEO_HEIGHT * VIDEO_WIDTH)*3; -- 3 bytes per pixel (RGB)
        bmp_record.FileSize  := (VIDEO_HEIGHT * VIDEO_WIDTH)*3 + 54;  -- 54 is the offset
        bmp_record.picwidth  := VIDEO_WIDTH;
        bmp_record.picheight := VIDEO_HEIGHT;

        for i in 0 to g_num_of_frames loop  -- number of frames to collect
            pixelCount := 0;
            lineCount  := 0;

            FILE_OPEN(file_status, pic_file, output_file & integer'image(i) & ".bmp", WRITE_MODE);
            if file_status  /= OPEN_OK then 
               report "file could not open" severity failure;
            else
               report "Opening bmp file number  " & integer'image(i)  severity note;
            end if;
            write_BmpHeader(pic_file, bmp_record);

            while (pixelCount /= VIDEO_WIDTH and lineCount /= VIDEO_HEIGHT) loop
               
               if (tvalid_i = '1') then
                    for dataStream in 0 to NUM_DATA_STREAMS-1 loop
                        pixel := tdata(dataStream);
                        PutPixel(pic_file, pixel);
                        pixelCount := pixelCount + 1;
                    end loop;
                end if;

                if tlast_i = '1' and tvalid_i = '1' then
                    pixelCount := 0;
                    lineCount  := lineCount + 1;
                end if;

               wait until rising_edge(axi_clk_i);

            end loop;

            FILE_CLOSE(pic_file);
        end loop;

        wait;

    end process;

end arch_write_bmp_file;        

--------------------------------------------------------------------------------
-- End File
--------------------------------------------------------------------------------
  
