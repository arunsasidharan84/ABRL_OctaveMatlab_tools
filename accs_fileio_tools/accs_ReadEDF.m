function [data, header] = accs_ReadEDF(filename,varargin)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% accs_ReadEDF
%       - To read eeg data from EDF/EDF+ format (http://www.edfplus.info/)
% 
% Usage: [data, header] = accs_ReadEDF(filename)
%        [data, header] = accs_ReadEDF(filename,importoption)
% 
% Inputs:
%		filename     = file name of the EEG data
% 
% Optional Input:
%       importoption =  2 : header + all data + annotation (default) 
%                       1 : header + all data (no annotation)
%                       0 : header only
%
% Outputs:
%       data 		= EEG data (channel x timepoints)
%		header		= structured information about the EEG data
% 
% DISCLAIMER: The code is a modified and optimised version of " ReadEDF.m":
%   https://in.mathworks.com/matlabcentral/fileexchange/38641-reading-and-saving-of-data-in-the-edf.
%
% ---------------------------------
% header - has following structure:
% ---------------------------------
% 
% header.patientID          - local patient identification data:  
%                           [patientID Sex(F or M) Birthdate (dd-MMM-yyyy) Name_name] default [X X X X]
%                           example: NNN-0001 M 01-JAN-2000 Ivanov_Ivav_Ivanovich
% or:
% header.patient            - structure of cells whith patient ID:
% header.patient.ID         - patient code, default XX
% header.patient.Sex        - Sex(F or M), default X
% header.patient.BirthDate  - birthdate in dd-MMM-yyyy format using the English 3-character abbreviations of the month in capitals default 01-JAN-2000
% header.patient.Name       - patient name, defaul X
% 
% header.recordID           - local recording identification data:  
%                           [Startdate dd-MMM-yyyy recordID technician_code equipment_code] default [Startdate X X X X]
%                           example: Startdate 02-MAR-2002 PSG-1234/2002 Petrov_7180 Telemetry03
% or:
% header.record             - structure of cells whith record ID:
% header.record.ID          - hospital administration code of the investigation, default X
% eader.record.Tech         - code specifying the responsible investigator or technician , default X
% header.record.Eq          - code specifying the used equipment, default X
%    
% header.StartDate     - startdate of recording (dd.mm.yy); default = 01.01.00
% header.StartTime     - starttime of recording (hh.mm.ss); default = 00.00.00
% header.duration      - signal block duration in seconds, default =1
% header.labels        - structure of cells with name of channels, by default there will be a numbering of channels
% header.transducer    - transducer type  or structure of cells with transducer type of channels, default=' '
% header.units         - physical dimension or structure of cells with  physical dimension of channels, default=' '
% header.prefilt       - prefiltering or structure of cells with prefiltering of channels, default=' ' -  HP:0.1Hz LP:75Hz N:50Hz
% 
% header.annotation.event      - structure of cells whith event name 
% header.annotation.duration   - vector with event duration (seconds)
% header.annotation.starttime  - vector with event startime  (seconds)
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Oct 2012; Andrey Shapkin
% Modified author: Apr 2018; Arun Sasidharan, ABRL
% 
% Copyright (C) 2012 Andrey Shapkin
% Copyright (C) 2018 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
% 
% Redistribution and use in source and binary forms, with or without
% modification, are permitted provided that the following conditions are
% met:
% 
%     * Redistributions of source code must retain the above copyright
%       notice, this list of conditions and the following disclaimer.
%     * Redistributions in binary form must reproduce the above copyright
%       notice, this list of conditions and the following disclaimer in
%       the documentation and/or other materials provided with the distribution
% 
% THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
% AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
% IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
% ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT OWNER OR CONTRIBUTORS BE
% LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
% CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
% SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
% INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
% CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
% ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
% POSSIBILITY OF SUCH DAMAGE.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% 
% Modified on 22 Apr 2018; by Arun Sasidharan; 
%   - Makes sure 'header.duration = 1' as this may happen for annotations 
%     generated by POLYMAN
% Modified on 02 May 2018; by Arun Sasidharan; 
%   - Removed header.duration for computing block size as it can go wrong when~=1
%   - Moved the deletion of empty annotation after the loop added sorting of 
%     annotation
% Modified on 21 Oct 2018; by Arun Sasidharan; 
%   - Takes care of annotations with just one '+' sign;
%     especially with multiple EDF annotation channels
% Modified on 06 Aug 2019; by Arun Sasidharan; 
%   - Compatibility issue in Octave corrected. The buffer function in 
%     octave had changed with new update. So replaced that step using
%     reshape
% Modified on 16 Nov 2019; by Arun Sasidharan; 
%   - Skips looping through empty annotations for improving speed
%   - Added option to read just header or data without annotations
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

%% Open the file
fid = fopen(filename,'r','ieee-le');

if nargin == 2
    importoption = varargin{1};
else
    importoption = 2;
end
    

%% PART 1: LOAD HEADER - GENERAL INFORMATION 
hdr              = char(fread(fid,256,'uchar')'); 
header.ver       = str2num(hdr(1:8));      % 8  ascii : version of this data format (0)
header.patientID = char(hdr(9:88));        % 80 ascii : local patient identification
header.recordID  = char(hdr(89:168));      % 80 ascii : local recording identification
header.startdate = char(hdr(169:176));     % 8  ascii : startdate of recording (dd.mm.yy)
header.starttime = char(hdr(177:184));     % 8  ascii : starttime of recording (hh.mm.ss)
header.length    = str2num (hdr(185:192)); % 8  ascii : number of bytes in header record
reserved         = hdr(193:236);           % 44 ascii : reserved [EDF+C]
header.records   = str2num (hdr(237:244)); % 8  ascii : number of data records (-1 if unknown)
header.duration  = str2num (hdr(245:252)); % 8  ascii : duration of a data record, in seconds
header.channels  = str2num (hdr(253:256)); % 4  ascii : number of signals (ns) in data record

%% PART 2: LOAD HEADER - CHANNEL INFORMATION
header.labels     = cellstr(char(fread(fid,[16,header.channels],'char')'));% ns * 16 ascii : ns * label (e.g. EEG FpzCz or Body temp)
header.transducer = cellstr(char(fread(fid,[80,header.channels],'char')'));% ns * 80 ascii : ns * transducer type (e.g. AgAgCl electrode)
header.units      = cellstr(char(fread(fid,[8,header.channels],'char')')); % ns * 8 ascii  : ns * physical dimension (e.g. uV or degreeC)
header.physmin    = str2num(char(fread(fid,[8,header.channels],'char')')); % ns * 8 ascii  : ns * physical minimum (e.g. -500 or 34)
header.physmax    = str2num(char(fread(fid,[8,header.channels],'char')')); % ns * 8 ascii  : ns * physical maximum (e.g. 500 or 40)
header.digmin     = str2num(char(fread(fid,[8,header.channels],'char')')); % ns * 8 ascii  : ns * digital minimum (e.g. -2048)
header.digmax     = str2num(char(fread(fid,[8,header.channels],'char')')); % ns * 8 ascii  : ns * digital maximum (e.g. 2047)
header.prefilt    = cellstr(char(fread(fid,[80,header.channels],'char')'));% ns * 80 ascii : ns * prefiltering (e.g. HP:0.1Hz LP:75Hz)
header.samplerate = str2num(char(fread(fid,[8,header.channels],'char')')); % ns * 8 ascii  : ns * nr of samples in each data record
reserved          = char(fread(fid,[32,header.channels],'char')');         % ns * 32 ascii : ns * reserved

% Get the channel indices with EDF Annotations
f1 = find(cellfun('isempty', regexp(header.labels, 'EDF Annotations', 'once'))==0);% Channels number with the EDF Annotations
f2 = find(cellfun('isempty', regexp(header.labels, 'Status', 'once'))==0);         % Channels number with the EDF Annotations
f  = [f1(:); f2(:)];

%% PART 3: Load the signals
if importoption > 0
    Ch_data = fread(fid,'int16');
end

%% Close the file
fclose(fid); 

%% PART 4: Transform the data
data = cell(1, header.channels);
if importoption > 0
    % If the quantity of blocks is not known
    if header.records < 0
        R               = sum(header.duration*header.samplerate);% Length of one block
        header.records  = fix(length(Ch_data)./R);               % Quantity of written down blocks
    end

    % Separating signal into blocks
    Ch_data = reshape(Ch_data, [], header.records);

    % Establishing calibration parametres
    sf = (header.physmax - header.physmin)./(header.digmax - header.digmin);
    dc = header.physmax - sf.* header.digmax;

    % Make sure 'header.duration = 1' as this may happen for annotations 
    % generated by POLYMAN
    if header.duration == 0
        header.duration = 1;
    end

    % Compute block size
    Rs = cumsum([1; header.samplerate]);% Removed header.duration for computing block size as it can go wrong when~=1

    % Separating signals of each channel from blocks 
    % and structuring into cells    
    for k = 1:header.channels
        data{k} = reshape(Ch_data(Rs(k):Rs(k+1)-1, :), [], 1);
        if sum(k==f)==0 % non Ànnotation
            % Calibration of the data
            data{k} = data{k}.*sf(k)+dc(k);
        end
    end
end
    
%% PART 5: READ ANNOTATIONS
header.annotation.event={};
header.annotation.starttime=[];
header.annotation.duration=[];
header.annotation.data={};
    
if importoption > 1
    if sum(f)>0
        try
            for p1=1:length(f)
                Annt = char(typecast(int16(data{f(p1)}), 'uint8'))';   
                ANsize = size(Annt);
                for p2 = 1:ANsize(1)

                    % Search for TALs starttime
                    Annt1  = Annt(p2, :); 
                    
                    % Separate annotation into blocks based on '+' (16-11-2019 Dr Arun Sasidharan)
                    Annt1 = regexp(Annt1,'\+','split');
                    Annt1(cellfun(@(x) isempty(x),Annt1)) = [];
                    
                    % Remove annotations that are empty (16-11-2019 Dr Arun Sasidharan)
                    % Annotations are between 2 null char (ASCII 20)
                    % So if these null char are consequtive that means no annotation
                    % Also if only one 2 null char (ASCII 20) then
                    % annotation is invalid (04-03-2021 Dr Arun Sasidharan)
                    indx_validAnnt = find(cellfun(@(x) length(find(x==20))>1,Annt1));
                    Annt_notempty = indx_validAnnt(cellfun(@(x) sum(diff(find(x==20)),2),Annt1(indx_validAnnt))~=1);

                    for p3 = Annt_notempty
                        A = ['+',Annt1{p3}]; % TALs block 
                        header.annotation.data = [header.annotation.data; A]; 

                        % Duration and starttime TALs
                        Tds = find(A==20 | A==21); 
                        if length(Tds)>2
                            td = str2num(A(Tds(1)+1:Tds(2)-1)); 
                            if isempty(td), td=0; end
                            header.annotation.duration  = [header.annotation.duration(:); td];
                            header.annotation.starttime = [header.annotation.starttime(:); str2double(A(2:Tds(1)-1))];
                            header.annotation.event     = [header.annotation.event; A(Tds(2)+1:Tds(end)-1)];
                        else
                            header.annotation.duration  = [header.annotation.duration(:); 0];
                            header.annotation.starttime = [header.annotation.starttime(:); str2double(A(2:Tds(1)-1))];
                            header.annotation.event     = [header.annotation.event; A(Tds(1)+1:Tds(end)-1)];
                        end
                    end
                end
            end
        catch error        
        end
    end

    % Delete empty annotations
    a = find(cell2mat(cellfun(@length, header.annotation.event, 'UniformOutput', false))==0);
    header.annotation.event(a)      = [];
    header.annotation.starttime(a)  = [];
    header.annotation.duration(a)   = [];
    header.annotation.data(a)       = [];

    % Sort the annotations based on start time
    [header.annotation.starttime,sort_indx] = sort(header.annotation.starttime);
    header.annotation.event                 = header.annotation.event(sort_indx);
    header.annotation.duration              = header.annotation.duration(sort_indx);
    header.annotation.data                  = header.annotation.data(sort_indx);
end

if importoption > 0
    % Remove unnecessary fields related to annotation channels
    header.samplerate(f)= [];
    header.channels     = header.channels-length(f);
    header.labels(f)    = [];
    header.transducer(f)= [];
    header.units(f)     = [];
    header.physmin(f)   = [];
    header.physmax(f)   = [];
    header.digmin(f)    = [];
    header.digmax(f)    = [];
    header.prefilt(f)   = [];
    data(f)             = [];
end

