function [ERPdetections] = bess_importERPdetectionsAscii(filename)
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% bess_importERPdetectionsAscii
%   - To import ERP parameters exported by BESS
% 
% Usage: [Eventdata] = bess_importERPdetectionsAscii(filename, noofevents)
% 
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
% Original author: Apr 2017; Arun Sasidharan, ABRL
% 
% Copyright (C) 2017 ABRL, Axxonet System Technologies Pvt Ltd., Bengaluru, India
% 
% Permission is hereby granted, free of charge, to any person obtaining a 
% copy of this software and associated documentation files (the "Software"), 
% to deal in the Software without restriction, including without limitation 
% the rights to use, copy, modify, merge, publish, distribute, sublicense, 
% and/or sell copies of the Software, and to permit persons to whom the 
% Software is furnished to do so, subject to the following conditions:
% 
% The above copyright notice and this permission notice shall be included 
% in all copies or substantial portions of the Software.
% 
% THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS 
% OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, 
% FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL 
% THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR 
% OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, 
% ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR 
% OTHER DEALINGS IN THE SOFTWARE.
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
  
%% Initialize variables.
if nargin<=2
    noofevents = 20000;
end

%% Get number of ERPs from the header lines
delimiter = {'\t'};
fileID = fopen(filename,'r');
headerdata = textscan(fileID, '%[^\n\r\t]', 5, 'ReturnOnError', true,'Delimiter', delimiter);
fclose(fileID);
ERPlist = headerdata{:}(3:end);

%% Create formatSpec based on number of ERPs 
formatSpec = '%s\t%s';
for ERPno = 1:length(ERPlist)
  formatSpec = [formatSpec,'\t%f\t%f'];% for peak and latency values
end
formatSpec = [formatSpec,'\n'];

%% Extract the peak and latency values
fileID = fopen(filename,'r');
[data,pos] = textscan(fileID, formatSpec, noofevents, 'ReturnOnError', true,'HeaderLines',6,'Delimiter', delimiter);
fclose(fileID);

% Remove the last line
for data_no = 1:length(data)
		data{data_no}(end) = [];
end

ERPdetections.bin = data{1};
ERPdetections.channel = data{2};
data_no = 3;
ERPdetections.peakamplitude = [];
ERPdetections.peaklatency = [];
ERPdetections.ERPlist = cell(1,length(ERPlist));
for ERPno = 1:length(ERPlist)
  ERPdetections.peakamplitude = [ERPdetections.peakamplitude,data{data_no}];
  data_no = data_no+1;
  ERPdetections.peaklatency = [ERPdetections.peaklatency,data{data_no}];
  data_no = data_no+1;
	ERPdetections.ERPlist{ERPno} = ERPlist{ERPno}(1:end-7);
end  


% ERPdetections.peakamplitude(intersect(find(strcmp(ERPdetections.bin,"Bin 1")),find(strcmp(ERPdetections.channel,"CZ"))),:)