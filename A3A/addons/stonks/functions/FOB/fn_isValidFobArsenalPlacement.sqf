params ["_record", "_placement"];
if !(_placement isEqualType [] && {count _placement == 2} && {_placement isEqualTypeParams [[], 0]}) exitWith {false};
_placement params ["_pos", "_direction"];
count _pos == 3 && {_pos isEqualTypeParams [0, 0, 0]} && {_pos findIf {!finite _x} == -1} &&
{finite _direction && {_direction >= 0 && {_direction < 360}}} &&
{_pos distance2D (_record # 1) <= (_record # 4)} && {!surfaceIsWater _pos} && {_pos # 2 >= -1 && {_pos # 2 <= 12}}
