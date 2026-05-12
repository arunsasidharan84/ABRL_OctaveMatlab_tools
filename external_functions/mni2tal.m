 function outpoints = mni2tal(inpoints)
% MNI2TAL - MNI to Talairach coordinates (best guess)
%
% outpoints = mni2tal(inpoints)
%
% inpoints - 3xN matrix, ie inpoints = [X Y Z]'
%
% outpoints - the Talairach coordinates (3xN matrix)
%
% See also, TAL2MNI, MNI2TAL_MATRIX &
% http://www.mrc-cbu.cam.ac.uk/Imaging/Common/mnispace.shtml
%
% $Revision: 1.3 $ $Date: 2004/12/10 18:15:20 $
% Licence:  GNU GPL, no express or implied warranties
% Matthew Brett 10/8/99, matthew.brett@mrc-cbu.cam.ac.uk
% modified 02/2003, Darren.Weber_at_radiology.ucsf.edu
%                   - removed dependence on spm_matrix and
%                     abstracted the matrix in case it changes
%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

[s1,s2] = size(inpoints);
if s1 ~= 3
    error('input must be a 3xN matrix')
end
 
% Transformation matrices, different zooms above/below AC
% rotn  = spm_matrix([0 0 0 0.05]); % similar to Rx(eye(3),-0.05), DLW
M2T.rotn  = [      1         0         0         0;
                   0    0.9988    0.0500         0;
                   0   -0.0500    0.9988         0;
                   0         0         0    1.0000 ];


% upz   = spm_matrix([0 0 0 0 0 0 0.99 0.97 0.92]);
M2T.upZ   = [ 0.9900         0         0         0;
                   0    0.9700         0         0;
                   0         0    0.9200         0;
                   0         0         0    1.0000 ];


% downz = spm_matrix([0 0 0 0 0 0 0.99 0.97 0.84]);
M2T.downZ = [ 0.9900         0         0         0;
                   0    0.9700         0         0;
                   0         0    0.8400         0;
                   0         0         0    1.0000 ];

inpoints = [inpoints; ones(1, size(inpoints, 2))];
 
tmp = inpoints(3,:) < 0;  % 1 if below AC
 
inpoints(:,  tmp) = (M2T.rotn * M2T.downZ) * inpoints(:,  tmp);
inpoints(:, ~tmp) = (M2T.rotn * M2T.upZ  ) * inpoints(:, ~tmp);

outpoints = inpoints(1:3, :);
 
return