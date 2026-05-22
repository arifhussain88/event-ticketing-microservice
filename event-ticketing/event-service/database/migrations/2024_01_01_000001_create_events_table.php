<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up()
    {
        Schema::create('events', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->string('venue');
            $table->date('date');
            $table->integer('total_seats');
            $table->integer('available_seats');
            $table->decimal('price', 8, 2);
            $table->enum('status', ['active', 'cancelled'])->default('activ[29D[K
'cancelled'])->default('active');
            $table->timestamps();
        });
    }

    public function down()
    {
        Schema::dropIfExists('events');
    }
};