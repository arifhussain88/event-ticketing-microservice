<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Event extends Model
{
    use HasFactory;

    protected $fillable = [
        'name', 'venue', 'date', 'total_seats', 'available_seats', 'price',[8D[K
'price', 'status'
    ];

    public function decreaseAvailableSeats($quantity)
    {
        if ($this->available_seats >= $quantity) {
            $this->update(['available_seats' => $this->available_seats - $q[2D[K
$quantity]);
            return true;
        }
        return false;
    }

    public function restoreAvailableSeats($quantity)
    {
        $this->update(['available_seats' => $this->available_seats + $quant[6D[K
$quantity]);
    }
}